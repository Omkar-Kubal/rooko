import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart' as rc;
import 'package:rooko/core/pro/pro_products.dart';
import 'package:rooko/core/pro/revenuecat_pro_billing_service.dart';

rc.PricingPhase _phase(String iso, int micros, String formatted) =>
    rc.PricingPhase(
      rc.Period(rc.PeriodUnit.unknown, 1, iso),
      null,
      null,
      rc.Price(formatted, micros, 'INR'),
      null,
    );

rc.SubscriptionOption _option(
  String id,
  List<rc.PricingPhase> phases, {
  String productId = rookoProSubscriptionProductId,
}) => rc.SubscriptionOption(
  id,
  '$productId:${id.split(':').first}',
  productId,
  phases,
  const [],
  !id.contains(':'),
  phases.last.billingPeriod,
  false,
  phases.last,
  null,
  null,
  null,
  null,
);

void main() {
  final yearlyBase = _option('yearly', [_phase('P1Y', 299000000, '₹299')]);
  final yearlyTrial = _option('yearly:trial', [
    _phase('P1M', 0, 'Free'),
    _phase('P1Y', 299000000, '₹299'),
  ]);

  test('yearly prefers the free-trial offer over the base plan', () {
    final choice = revenueCatPlanFromOptions(ProPlanId.yearly, [
      yearlyBase,
      yearlyTrial,
    ])!;
    expect(choice.option, yearlyTrial);
    expect(choice.plan.price, '₹299');
    expect(choice.plan.freeTrialPeriod, 'P1M');
  });

  test('monthly ignores trial offers and other base plans', () {
    final monthlyBase = _option('monthly', [_phase('P1M', 49000000, '₹49')]);
    final monthlyTrial = _option('monthly:trial', [
      _phase('P7D', 0, 'Free'),
      _phase('P1M', 49000000, '₹49'),
    ]);
    final choice = revenueCatPlanFromOptions(ProPlanId.monthly, [
      monthlyTrial,
      yearlyBase,
      monthlyBase,
    ])!;
    expect(choice.option, monthlyBase);
    expect(choice.plan.freeTrialPeriod, isNull);
  });

  test('options from another product are rejected', () {
    final other = _option('yearly', [
      _phase('P1Y', 299000000, '₹299'),
    ], productId: 'other_product');
    expect(revenueCatPlanFromOptions(ProPlanId.yearly, [other]), isNull);
    expect(revenueCatPlanFromOptions(ProPlanId.lifetime, [yearlyBase]), isNull);
  });
}
