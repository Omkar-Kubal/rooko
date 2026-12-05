import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pro_billing_service.dart';
import 'pro_products.dart';
import 'revenuecat_pro_billing_service.dart';

/// Purchase results the paywall reacts to.
enum ProPurchaseOutcome { purchased, pending, cancelled, error }

/// Debug and profile builds can force Pro with
/// `--dart-define=ROOKO_TEST_PRO_UNLOCK=true`; release builds ignore it.
bool isProTestingOverrideEnabled({
  required bool isReleaseMode,
  required bool configured,
}) => configured && !isReleaseMode;

/// Local convenience cache of the last confirmed unlock. Not a trusted source:
/// it is reconciled with Google Play on startup, resume, and restore.
abstract interface class ProEntitlementCache {
  Future<bool> isUnlocked();
  Future<void> saveUnlock();
  Future<void> clearUnlock();
}

class SharedPreferencesProEntitlementCache implements ProEntitlementCache {
  const SharedPreferencesProEntitlementCache();

  static const _unlockedKey = 'rooko_pro_unlocked';
  static const _confirmedAtKey = 'rooko_pro_confirmed_at';

  @override
  Future<bool> isUnlocked() async =>
      (await SharedPreferences.getInstance()).getBool(_unlockedKey) ?? false;

  @override
  Future<void> saveUnlock() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await Future.wait([
      preferences.setBool(_unlockedKey, true),
      preferences.setString(
        _confirmedAtKey,
        DateTime.now().toUtc().toIso8601String(),
      ),
    ]);
    if (saved.any((ok) => !ok)) throw StateError('Pro could not be saved.');
  }

  @override
  Future<void> clearUnlock() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_unlockedKey);
    await preferences.remove(_confirmedAtKey);
  }
}

/// Mirrors the entitlement to Kotlin so the pause service can honor it.
abstract interface class ProEntitlementMirror {
  Future<void> setActive(bool active);
}

class MethodChannelProEntitlementMirror implements ProEntitlementMirror {
  const MethodChannelProEntitlementMirror({
    this.channel = const MethodChannel('com.heykakaa.rooko/pro_v1'),
  });

  final MethodChannel channel;

  @override
  Future<void> setActive(bool active) async {
    try {
      await channel.invokeMethod<void>('setEntitlement', <String, Object?>{
        'active': active,
      });
    } catch (_) {
      // The pause service keeps its last value until the next successful sync.
    }
  }
}

/// Rooko Pro entitlement, following the Sync Spend client-only billing model.
/// A missing purchase clears Pro only when Google Play answered; when Play is
/// unavailable the cached result stays until a later successful check.
class ProController extends ChangeNotifier with WidgetsBindingObserver {
  ProController({
    required this._billing,
    this._cache = const SharedPreferencesProEntitlementCache(),
    this._mirror = const MethodChannelProEntitlementMirror(),
    this._testUnlock = false,
    this._observeLifecycle = true,
  });

  /// App-wide instance. Tests replace it before use.
  static ProController shared = ProController(
    billing: revenueCatAndroidApiKey.isEmpty
        ? InAppPurchaseProBillingService()
        : RevenueCatProBillingService(),
    testUnlock: isProTestingOverrideEnabled(
      isReleaseMode: kReleaseMode,
      configured: const bool.fromEnvironment('ROOKO_TEST_PRO_UNLOCK'),
    ),
  );

  final ProBillingService _billing;
  final ProEntitlementCache _cache;
  final ProEntitlementMirror _mirror;
  final bool _testUnlock;
  final bool _observeLifecycle;
  final _outcomes = StreamController<ProPurchaseOutcome>.broadcast();
  StreamSubscription<List<ProPurchaseEvent>>? _purchaseSub;
  Future<void>? _startup;
  Future<void> _tail = Future<void>.value();
  bool? _mirrored;

  bool _active = false;
  bool _loaded = false;
  bool _loading = false;
  bool _pending = false;
  bool _billingAvailable = false;
  ProCatalog _catalog = const ProCatalog(plans: []);
  String? _message;

  bool get active => _active;
  bool get loaded => _loaded;
  bool get loading => _loading;
  bool get pending => _pending;
  bool get billingAvailable => _billingAvailable;
  List<ProPlan> get plans => _catalog.plans;
  String? get message => _message;
  Stream<ProPurchaseOutcome> get purchaseOutcomes => _outcomes.stream;

  /// Starts once: reads the cache, loads plans, and reconciles with Play.
  Future<void> load() => _startup ??= _start();

  Future<void> _start() async {
    if (_testUnlock) {
      _loaded = true;
      await _setActive(true);
      return;
    }
    _loading = true;
    notifyListeners();
    _purchaseSub = _billing.purchaseUpdates.listen(
      (events) => _serialize(() => _handlePurchases(events)),
      onError: (Object _) => _serialize(_handleStreamError),
    );
    if (_observeLifecycle) WidgetsBinding.instance.addObserver(this);

    await _setActive(await _readCache());
    _billingAvailable = await _isAvailable();
    if (!_billingAvailable) {
      _catalog = const ProCatalog.unavailable(
        'Payments are not available on this device.',
      );
      _message = _catalog.errorMessage;
      _finishLoading();
      return;
    }
    _catalog = await _loadCatalog();
    final ownership = await _billing.queryOwnership();
    await _serialize(() => _applyOwnership(ownership));
    _finishLoading();
  }

  void _finishLoading() {
    _loaded = true;
    _loading = false;
    notifyListeners();
  }

  /// Retries plan loading, for example from the paywall's Try again.
  Future<void> reloadCatalog() async {
    await load();
    if (_testUnlock) return;
    _loading = true;
    notifyListeners();
    _billingAvailable = await _isAvailable();
    _catalog = _billingAvailable
        ? await _loadCatalog()
        : const ProCatalog.unavailable(
            'Payments are not available on this device.',
          );
    _message = _catalog.errorMessage;
    _finishLoading();
  }

  /// Opens the Google Play purchase sheet. Returns false if it could not open.
  Future<bool> purchase(ProPlanId plan) async {
    await load();
    if (_active || _catalog.plan(plan) == null) return false;
    try {
      await _billing.buy(plan);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Re-queries Google Play. Returns whether Pro is active afterwards.
  Future<bool> restore() async {
    await load();
    if (_testUnlock) return _active;
    final ownership = await _billing.restoreOwnership();
    await _serialize(() => _applyOwnership(ownership));
    return _active;
  }

  Future<void> reconcile() async {
    await load();
    if (_testUnlock) return;
    final ownership = await _billing.queryOwnership();
    await _serialize(() => _applyOwnership(ownership));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _loaded) unawaited(reconcile());
  }

  Future<void> _applyOwnership(ProOwnershipSnapshot ownership) async {
    if (ownership.owned) {
      await _deliver(ownership.events);
      _pending = false;
      _message = null;
      await _setActive(true);
      return;
    }
    if (!ownership.isAuthoritative) {
      // Keep the cached result until Google Play can answer.
      _message = ownership.queryError;
      await _setActive(await _readCache());
      return;
    }
    try {
      await _cache.clearUnlock();
    } catch (_) {
      // Clearing failed; the in-memory state still follows Google Play.
    }
    _pending = ownership.pending;
    _message = ownership.pending
        ? 'Purchase pending. Pro unlocks when Google Play confirms it.'
        : null;
    await _setActive(false);
  }

  Future<void> _handlePurchases(List<ProPurchaseEvent> events) async {
    for (final event in events.where((event) => event.isRookoPro)) {
      switch (event.state) {
        case ProPurchaseState.purchased:
        case ProPurchaseState.restored:
          await _deliver([event]);
          _pending = false;
          _message = null;
          await _setActive(true);
          _outcomes.add(ProPurchaseOutcome.purchased);
        case ProPurchaseState.pending:
          if (_active) continue;
          _pending = true;
          notifyListeners();
          _outcomes.add(ProPurchaseOutcome.pending);
        case ProPurchaseState.canceled:
          if (_active) continue;
          await _billing.completePurchase(event);
          _outcomes.add(ProPurchaseOutcome.cancelled);
        case ProPurchaseState.error:
          if (_active) continue;
          await _billing.completePurchase(event);
          _outcomes.add(ProPurchaseOutcome.error);
      }
    }
  }

  Future<void> _handleStreamError() async {
    if (!_active) _outcomes.add(ProPurchaseOutcome.error);
  }

  /// Saves the unlock, then acknowledges owned purchases with Google Play.
  Future<void> _deliver(List<ProPurchaseEvent> events) async {
    try {
      await _cache.saveUnlock();
    } catch (_) {
      // Pro stays active for this session; the next reconcile retries.
    }
    for (final event in events) {
      if (!event.isRookoPro ||
          !event.isOwned ||
          !event.pendingCompletePurchase) {
        continue;
      }
      try {
        await _billing.completePurchase(event);
      } catch (_) {
        // Google Play redelivers unacknowledged purchases on the next query.
      }
    }
  }

  Future<void> _setActive(bool value) async {
    final changed = _active != value;
    _active = value;
    if (_mirrored != value) {
      _mirrored = value;
      await _mirror.setActive(value);
    }
    if (changed) notifyListeners();
  }

  Future<bool> _readCache() async {
    try {
      return await _cache.isUnlocked();
    } catch (_) {
      return _active;
    }
  }

  Future<bool> _isAvailable() async {
    try {
      return await _billing.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<ProCatalog> _loadCatalog() async {
    try {
      return await _billing.loadCatalog();
    } catch (_) {
      return const ProCatalog.unavailable('Plans are not available yet.');
    }
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        result.complete(await action());
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    });
    return result.future;
  }

  @override
  void dispose() {
    if (_observeLifecycle) WidgetsBinding.instance.removeObserver(this);
    _purchaseSub?.cancel();
    _outcomes.close();
    super.dispose();
  }
}
