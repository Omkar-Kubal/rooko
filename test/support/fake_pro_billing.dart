import 'dart:async';

import 'package:rooko/core/pro/pro_billing_service.dart';
import 'package:rooko/core/pro/pro_controller.dart';
import 'package:rooko/core/pro/pro_products.dart';

class FakeProBillingService implements ProBillingService {
  FakeProBillingService({
    this.available = true,
    this.plans = const [],
    this.owned = false,
    this.queryError,
    this.buyThrows = false,
  });

  bool available;
  List<ProPlan> plans;
  bool owned;
  String? queryError;
  bool buyThrows;
  final List<ProPlanId> purchases = [];
  int completed = 0;
  final _updates = StreamController<List<ProPurchaseEvent>>.broadcast();

  @override
  Stream<List<ProPurchaseEvent>> get purchaseUpdates => _updates.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProCatalog> loadCatalog() async => ProCatalog(
    plans: plans,
    errorMessage: plans.isEmpty ? 'Plans are not available yet.' : null,
  );

  @override
  Future<void> buy(ProPlanId plan) async {
    if (buyThrows) throw StateError('no');
    purchases.add(plan);
  }

  @override
  Future<ProOwnershipSnapshot> queryOwnership() async =>
      ProOwnershipSnapshot.fromEvents([
        if (owned)
          const ProPurchaseEvent(
            productId: rookoProSubscriptionProductId,
            state: ProPurchaseState.restored,
          ),
      ], queryError: queryError);

  @override
  Future<ProOwnershipSnapshot> restoreOwnership() => queryOwnership();

  @override
  Future<void> completePurchase(ProPurchaseEvent event) async => completed++;

  void emit(
    ProPurchaseState state, {
    String productId = rookoProLifetimeProductId,
  }) {
    if (state == ProPurchaseState.purchased ||
        state == ProPurchaseState.restored) {
      owned = true;
    }
    _updates.add([
      ProPurchaseEvent(
        productId: productId,
        state: state,
        pendingCompletePurchase: true,
      ),
    ]);
  }
}

class MemoryProEntitlementCache implements ProEntitlementCache {
  MemoryProEntitlementCache({this.unlocked = false});
  bool unlocked;

  @override
  Future<bool> isUnlocked() async => unlocked;

  @override
  Future<void> saveUnlock() async => unlocked = true;

  @override
  Future<void> clearUnlock() async => unlocked = false;
}

class RecordingProEntitlementMirror implements ProEntitlementMirror {
  final List<bool> values = [];

  @override
  Future<void> setActive(bool active) async => values.add(active);
}

ProController testProController({
  FakeProBillingService? billing,
  MemoryProEntitlementCache? cache,
  RecordingProEntitlementMirror? mirror,
  bool testUnlock = false,
}) => ProController(
  billing: billing ?? FakeProBillingService(),
  cache: cache ?? MemoryProEntitlementCache(),
  mirror: mirror ?? RecordingProEntitlementMirror(),
  testUnlock: testUnlock,
  observeLifecycle: false,
);

const testYearlyPlan = ProPlan(
  id: ProPlanId.yearly,
  price: '₹799.00',
  priceAmountMicros: 799000000,
  billingPeriod: 'P1Y',
);

const testMonthlyPlan = ProPlan(
  id: ProPlanId.monthly,
  price: '₹99.00',
  priceAmountMicros: 99000000,
  billingPeriod: 'P1M',
);

const testLifetimePlan = ProPlan(
  id: ProPlanId.lifetime,
  price: '₹1,999.00',
  priceAmountMicros: 1999000000,
);
