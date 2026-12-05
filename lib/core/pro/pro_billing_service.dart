import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import 'pro_products.dart';

enum ProPurchaseState { purchased, restored, pending, canceled, error }

/// A purchase update reduced to what entitlement needs. Tokens stay in memory.
class ProPurchaseEvent {
  const ProPurchaseEvent({
    required this.productId,
    required this.state,
    this._pendingCompletePurchase,
    this._rawPurchase,
  });

  final String productId;
  final ProPurchaseState state;
  final bool? _pendingCompletePurchase;
  final PurchaseDetails? _rawPurchase;

  bool get isRookoPro => rookoProProductIds.contains(productId);
  bool get isOwned =>
      state == ProPurchaseState.purchased || state == ProPurchaseState.restored;

  bool get pendingCompletePurchase =>
      _pendingCompletePurchase ??
      _rawPurchase?.pendingCompletePurchase ??
      false;
}

class ProOwnershipSnapshot {
  ProOwnershipSnapshot({
    required this.owned,
    required this.pending,
    required List<ProPurchaseEvent> events,
    this.queryError,
  }) : events = List.unmodifiable(events);

  factory ProOwnershipSnapshot.fromEvents(
    List<ProPurchaseEvent> events, {
    String? queryError,
  }) {
    final pro = events.where((event) => event.isRookoPro);
    return ProOwnershipSnapshot(
      owned: pro.any((event) => event.isOwned),
      pending: pro.any((event) => event.state == ProPurchaseState.pending),
      events: events,
      queryError: queryError,
    );
  }

  final bool owned;
  final bool pending;
  final List<ProPurchaseEvent> events;
  final String? queryError;

  /// True when Google Play answered; only then may a missing purchase clear Pro.
  bool get isAuthoritative => queryError == null;
}

class ProCatalog {
  const ProCatalog({required this.plans, this.errorMessage});

  const ProCatalog.unavailable(String message)
    : plans = const [],
      errorMessage = message;

  /// Plans in display order: Yearly, Monthly, Lifetime.
  final List<ProPlan> plans;
  final String? errorMessage;

  ProPlan? plan(ProPlanId id) {
    for (final plan in plans) {
      if (plan.id == id) return plan;
    }
    return null;
  }
}

abstract interface class ProBillingService {
  Stream<List<ProPurchaseEvent>> get purchaseUpdates;
  Future<bool> isAvailable();
  Future<ProCatalog> loadCatalog();

  /// Starts the Google Play purchase sheet. Throws when it cannot start.
  Future<void> buy(ProPlanId plan);
  Future<ProOwnershipSnapshot> queryOwnership();

  /// Like [queryOwnership], but also recovers purchases made under another
  /// install. Used by the paywall's Restore action.
  Future<ProOwnershipSnapshot> restoreOwnership();
  Future<void> completePurchase(ProPurchaseEvent event);
}

/// Client-only Google Play Billing through the official Flutter plugin,
/// following the Sync Spend design. Purchase tokens are never stored or logged.
class InAppPurchaseProBillingService implements ProBillingService {
  InAppPurchaseProBillingService({this._inAppPurchase});

  final InAppPurchase? _inAppPurchase;
  final Map<ProPlanId, ProductDetails> _products = {};

  InAppPurchase get _billing => _inAppPurchase ?? InAppPurchase.instance;

  @override
  Stream<List<ProPurchaseEvent>> get purchaseUpdates => _billing.purchaseStream
      .map((purchases) => purchases.map(_mapPurchase).toList());

  @override
  Future<bool> isAvailable() => _billing.isAvailable();

  @override
  Future<ProCatalog> loadCatalog() async {
    final response = await _billing.queryProductDetails(rookoProProductIds);
    _products.clear();
    final found = <ProPlanId, ProPlan>{};
    for (final product in response.productDetails) {
      final mapped = _mapProduct(product);
      if (mapped == null) continue;
      if (shouldUseProOffer(found[mapped.id], mapped)) {
        found[mapped.id] = mapped;
        _products[mapped.id] = product;
      }
    }
    final plans = [
      for (final id in ProPlanId.values)
        if (found[id] != null) found[id]!,
    ];
    return ProCatalog(
      plans: plans,
      errorMessage:
          response.error?.message ??
          (plans.isEmpty ? 'Plans are not available yet.' : null),
    );
  }

  ProPlan? _mapProduct(ProductDetails product) {
    if (product is! GooglePlayProductDetails) return null;
    final wrapper = product.productDetails;
    if (product.id == rookoProLifetimeProductId &&
        wrapper.productType == ProductType.inapp) {
      return ProPlan(
        id: ProPlanId.lifetime,
        price: product.price,
        priceAmountMicros: (product.rawPrice * 1000000).round(),
      );
    }
    final index = product.subscriptionIndex;
    final offers = wrapper.subscriptionOfferDetails;
    if (product.id != rookoProSubscriptionProductId ||
        index == null ||
        offers == null ||
        index >= offers.length) {
      return null;
    }
    final offer = offers[index];
    final id = switch (offer.basePlanId) {
      'yearly' => ProPlanId.yearly,
      'monthly' => ProPlanId.monthly,
      _ => null,
    };
    if (id == null) return null;
    return subscriptionPlanFromPhases(id, [
      for (final phase in offer.pricingPhases)
        ProPricingPhase(
          formattedPrice: phase.formattedPrice,
          priceAmountMicros: phase.priceAmountMicros,
          billingPeriod: phase.billingPeriod,
        ),
    ]);
  }

  @override
  Future<void> buy(ProPlanId plan) async {
    final product = _products[plan];
    if (product == null) throw StateError('This plan is not available yet.');
    final launched = await _billing.buyNonConsumable(
      purchaseParam: GooglePlayPurchaseParam(productDetails: product),
    );
    if (!launched) throw StateError('Google Play did not start the purchase.');
  }

  @override
  Future<ProOwnershipSnapshot> queryOwnership() async {
    try {
      final response = await _billing
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
          .queryPastPurchases();
      return ProOwnershipSnapshot.fromEvents(
        response.pastPurchases.map(_mapPurchase).toList(),
        queryError: response.error?.message,
      );
    } catch (_) {
      return ProOwnershipSnapshot.fromEvents(
        const [],
        queryError: 'Unable to verify purchases with Google Play.',
      );
    }
  }

  @override
  Future<ProOwnershipSnapshot> restoreOwnership() => queryOwnership();

  @override
  Future<void> completePurchase(ProPurchaseEvent event) async {
    final purchase = event._rawPurchase;
    if (purchase == null || !purchase.pendingCompletePurchase) return;
    await _billing.completePurchase(purchase);
  }

  static ProPurchaseEvent _mapPurchase(PurchaseDetails purchase) =>
      ProPurchaseEvent(
        productId: purchase.productID,
        state: switch (purchase.status) {
          PurchaseStatus.purchased => ProPurchaseState.purchased,
          PurchaseStatus.restored => ProPurchaseState.restored,
          PurchaseStatus.pending => ProPurchaseState.pending,
          PurchaseStatus.canceled => ProPurchaseState.canceled,
          PurchaseStatus.error => ProPurchaseState.error,
        },
        rawPurchase: purchase,
      );
}
