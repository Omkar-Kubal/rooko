import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' as rc;

import 'pro_billing_service.dart';
import 'pro_products.dart';

/// Public RevenueCat Android SDK key, passed with
/// `--dart-define=REVENUECAT_ANDROID_API_KEY=goog_...`. Empty means this build
/// falls back to [InAppPurchaseProBillingService].
const revenueCatAndroidApiKey = String.fromEnvironment(
  'REVENUECAT_ANDROID_API_KEY',
);

/// RevenueCat entitlement that unlocks Rooko Pro.
const rookoProEntitlementId = 'pro';

/// Google Play Billing through RevenueCat, which verifies purchases on its
/// servers (FR-079). Rooko itself never stores or logs purchase tokens.
class RevenueCatProBillingService implements ProBillingService {
  final _updates = StreamController<List<ProPurchaseEvent>>.broadcast();
  final Map<ProPlanId, rc.Package> _packages = {};
  final Map<ProPlanId, rc.SubscriptionOption> _options = {};
  Future<bool>? _configuration;

  @override
  Stream<List<ProPurchaseEvent>> get purchaseUpdates => _updates.stream;

  @override
  Future<bool> isAvailable() => _configuration ??= _configure();

  Future<bool> _configure() async {
    if (defaultTargetPlatform != TargetPlatform.android ||
        revenueCatAndroidApiKey.isEmpty) {
      return false;
    }
    try {
      await rc.Purchases.setLogLevel(rc.LogLevel.warn);
      if (!await rc.Purchases.isConfigured) {
        await rc.Purchases.configure(
          rc.PurchasesConfiguration(revenueCatAndroidApiKey),
        );
      }
      rc.Purchases.addCustomerInfoUpdateListener(
        (info) => _updates.add(_ownershipFromInfo(info).events),
      );
      return true;
    } catch (_) {
      _configuration = null;
      return false;
    }
  }

  @override
  Future<ProCatalog> loadCatalog() async {
    if (!await isAvailable()) {
      return const ProCatalog.unavailable(
        'Payments are not available on this device.',
      );
    }
    final offering = (await rc.Purchases.getOfferings()).current;
    _packages.clear();
    _options.clear();
    final found = <ProPlanId, ProPlan>{};
    final lifetime = offering?.lifetime;
    if (lifetime != null &&
        lifetime.storeProduct.identifier == rookoProLifetimeProductId) {
      final product = lifetime.storeProduct;
      _packages[ProPlanId.lifetime] = lifetime;
      found[ProPlanId.lifetime] = ProPlan(
        id: ProPlanId.lifetime,
        price: product.priceString,
        priceAmountMicros: (product.price * 1000000).round(),
      );
    }
    for (final (id, package) in [
      (ProPlanId.yearly, offering?.annual),
      (ProPlanId.monthly, offering?.monthly),
    ]) {
      if (package == null) continue;
      final choice = revenueCatPlanFromOptions(
        id,
        package.storeProduct.subscriptionOptions ?? const [],
      );
      if (choice == null) continue;
      _packages[id] = package;
      _options[id] = choice.option;
      found[id] = choice.plan;
    }
    final plans = [
      for (final id in ProPlanId.values)
        if (found[id] != null) found[id]!,
    ];
    return ProCatalog(
      plans: plans,
      errorMessage: plans.isEmpty ? 'Plans are not available yet.' : null,
    );
  }

  /// Starts the purchase; its result arrives on [purchaseUpdates].
  @override
  Future<void> buy(ProPlanId plan) async {
    final package = _packages[plan];
    if (!await isAvailable() || package == null) {
      throw StateError('This plan is not available yet.');
    }
    final option = _options[plan];
    final params = option == null
        ? rc.PurchaseParams.package(package)
        : rc.PurchaseParams.subscriptionOption(option);
    final productId = package.storeProduct.identifier.split(':').first;
    unawaited(_purchase(params, productId));
  }

  Future<void> _purchase(rc.PurchaseParams params, String productId) async {
    try {
      final result = await rc.Purchases.purchase(params);
      final ownership = _ownershipFromInfo(result.customerInfo);
      _updates.add(
        ownership.owned
            ? ownership.events
            : [
                ProPurchaseEvent(
                  productId: productId,
                  state: ProPurchaseState.error,
                ),
              ],
      );
    } on PlatformException catch (error) {
      final state = switch (rc.PurchasesErrorHelper.getErrorCode(error)) {
        rc.PurchasesErrorCode.purchaseCancelledError =>
          ProPurchaseState.canceled,
        rc.PurchasesErrorCode.paymentPendingError => ProPurchaseState.pending,
        _ => ProPurchaseState.error,
      };
      _updates.add([ProPurchaseEvent(productId: productId, state: state)]);
    } catch (_) {
      _updates.add([
        ProPurchaseEvent(productId: productId, state: ProPurchaseState.error),
      ]);
    }
  }

  @override
  Future<ProOwnershipSnapshot> queryOwnership() =>
      _ownership(rc.Purchases.getCustomerInfo);

  /// Restores Google Play purchases into this RevenueCat user, for example
  /// after a reinstall created a new anonymous user.
  @override
  Future<ProOwnershipSnapshot> restoreOwnership() =>
      _ownership(rc.Purchases.restorePurchases);

  Future<ProOwnershipSnapshot> _ownership(
    Future<rc.CustomerInfo> Function() read,
  ) async {
    if (!await isAvailable()) {
      return ProOwnershipSnapshot.fromEvents(
        const [],
        queryError: 'Payments are not available on this device.',
      );
    }
    try {
      return _ownershipFromInfo(await read());
    } catch (_) {
      return ProOwnershipSnapshot.fromEvents(
        const [],
        queryError: 'Unable to verify purchases with Google Play.',
      );
    }
  }

  /// RevenueCat acknowledges Google Play purchases itself.
  @override
  Future<void> completePurchase(ProPurchaseEvent event) async {}

  static ProOwnershipSnapshot _ownershipFromInfo(rc.CustomerInfo info) {
    final pro = info.entitlements.active[rookoProEntitlementId];
    final productId = pro?.productIdentifier.split(':').first;
    final owned =
        pro != null &&
        pro.isActive &&
        productId != null &&
        rookoProProductIds.contains(productId);
    return ProOwnershipSnapshot.fromEvents([
      if (owned)
        ProPurchaseEvent(
          productId: productId,
          state: ProPurchaseState.purchased,
        ),
    ]);
  }
}

/// Picks the subscription option to sell for [id] from RevenueCat's options for
/// `rooko_pro:<basePlan>`, applying the same offer rule as Play-only billing.
({ProPlan plan, rc.SubscriptionOption option})? revenueCatPlanFromOptions(
  ProPlanId id,
  List<rc.SubscriptionOption> options,
) {
  final basePlanId = switch (id) {
    ProPlanId.yearly => 'yearly',
    ProPlanId.monthly => 'monthly',
    ProPlanId.lifetime => null,
  };
  if (basePlanId == null) return null;
  ({ProPlan plan, rc.SubscriptionOption option})? best;
  for (final option in options) {
    if (option.productId != rookoProSubscriptionProductId ||
        option.id.split(':').first != basePlanId ||
        option.isPrepaid) {
      continue;
    }
    final plan = subscriptionPlanFromPhases(id, [
      for (final phase in option.pricingPhases)
        ProPricingPhase(
          formattedPrice: phase.price.formatted,
          priceAmountMicros: phase.price.amountMicros,
          billingPeriod: phase.billingPeriod?.iso8601 ?? '',
        ),
    ]);
    if (plan == null || !shouldUseProOffer(best?.plan, plan)) continue;
    best = (plan: plan, option: option);
  }
  return best;
}
