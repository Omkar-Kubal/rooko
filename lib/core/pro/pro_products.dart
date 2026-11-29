/// Rooko Pro products in Google Play (SRS FR-079). Prices come only from Play.
enum ProPlanId { yearly, monthly, lifetime }

/// One-time, non-consumable unlock.
const rookoProLifetimeProductId = 'rooko_pro_lifetime';

/// Auto-renewing subscription with `yearly` and `monthly` base plans.
const rookoProSubscriptionProductId = 'rooko_pro';

const rookoProProductIds = {
  rookoProLifetimeProductId,
  rookoProSubscriptionProductId,
};

class ProPlan {
  const ProPlan({
    required this.id,
    required this.price,
    required this.priceAmountMicros,
    this.billingPeriod,
    this.freeTrialPeriod,
  });

  final ProPlanId id;

  /// Localized price exactly as Google Play formats it.
  final String price;
  final int priceAmountMicros;

  /// ISO 8601 period such as `P1Y`; null for the lifetime unlock.
  final String? billingPeriod;
  final String? freeTrialPeriod;

  String get productId => id == ProPlanId.lifetime
      ? rookoProLifetimeProductId
      : rookoProSubscriptionProductId;
}

/// One pricing phase of a subscription offer.
class ProPricingPhase {
  const ProPricingPhase({
    required this.formattedPrice,
    required this.priceAmountMicros,
    required this.billingPeriod,
  });

  final String formattedPrice;
  final int priceAmountMicros;
  final String billingPeriod;
}

/// Picks the paid recurring phase and an optional leading free trial.
ProPlan? subscriptionPlanFromPhases(
  ProPlanId id,
  List<ProPricingPhase> phases,
) {
  final paid = phases.lastWhere(
    (phase) => phase.priceAmountMicros > 0,
    orElse: () => const ProPricingPhase(
      formattedPrice: '',
      priceAmountMicros: 0,
      billingPeriod: '',
    ),
  );
  if (paid.priceAmountMicros <= 0) return null;
  final first = phases.isEmpty ? null : phases.first;
  final trial =
      first != null && first.priceAmountMicros == 0 && phases.length > 1
      ? first.billingPeriod
      : null;
  return ProPlan(
    id: id,
    price: paid.formattedPrice,
    priceAmountMicros: paid.priceAmountMicros,
    billingPeriod: paid.billingPeriod,
    freeTrialPeriod: trial,
  );
}

/// First-release offer plan (docs/strategy/2026-11-29-rooko-pro-pricing.md):
/// only Yearly may carry a free trial, and it is preferred over the plain
/// yearly base plan. Monthly and Lifetime use their plain price only, so a
/// stray Play Console offer cannot change the launch plan.
bool shouldUseProOffer(ProPlan? existing, ProPlan candidate) {
  final hasTrial = candidate.freeTrialPeriod != null;
  if (hasTrial && candidate.id != ProPlanId.yearly) return false;
  if (existing == null) return true;
  return existing.freeTrialPeriod == null && hasTrial;
}

/// Plain-language period for an ISO 8601 Play period like `P1Y` or `P7D`.
String? describeProPeriod(String? period, {bool trial = false}) {
  if (period == null) return null;
  final match = RegExp(r'^P(\d+)([DWMY])$').firstMatch(period);
  if (match == null) return null;
  final count = int.parse(match.group(1)!);
  final unit = switch (match.group(2)) {
    'D' => 'day',
    'W' => 'week',
    'M' => 'month',
    _ => 'year',
  };
  if (trial) return '$count-$unit free trial';
  return count == 1 ? unit : '$count ${unit}s';
}

/// Whole-percent saving of [yearly] against twelve months of [monthly].
int? proYearlySavingPercent(ProPlan? yearly, ProPlan? monthly) {
  if (yearly == null || monthly == null) return null;
  if (yearly.billingPeriod != 'P1Y' || monthly.billingPeriod != 'P1M') {
    return null;
  }
  final fullYear = monthly.priceAmountMicros * 12;
  if (fullYear <= 0 || yearly.priceAmountMicros <= 0) return null;
  final percent = ((1 - yearly.priceAmountMicros / fullYear) * 100).floor();
  return percent >= 5 ? percent : null;
}
