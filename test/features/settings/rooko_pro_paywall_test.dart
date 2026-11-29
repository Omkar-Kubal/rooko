import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/core/design_system/app_theme.dart';
import 'package:rooko/core/pro/pro_billing_service.dart';
import 'package:rooko/core/pro/pro_controller.dart';
import 'package:rooko/core/pro/pro_products.dart';
import 'package:rooko/features/settings/focus_tools_screen.dart';
import 'package:rooko/features/settings/rooko_pro_paywall.dart';

import '../../support/fake_pro_billing.dart';

Widget _paywallApp(ProController pro, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => showRookoProPaywall(context, pro: pro),
          child: const Text('open'),
        ),
      ),
    ),
  ),
);

Widget _focusToolsApp(ProController pro) => MaterialApp(
  theme: AppTheme.light,
  home: FocusToolsScreen(
    pro: pro,
    openInstagramProfile: (_) async => true,
    openInstagramHashtag: (_) async => true,
    openInstagramApp: () async => true,
    openYoutubeDestination: (_) async => true,
    openYoutubeSearch: (_) async => true,
    openYoutubeApp: () async => true,
    openExternalBrowser: (_) async => true,
    onSuccessfulLaunch: () {},
  ),
);

Future<void> _openPaywall(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void _phone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}

const _allPlans = [testYearlyPlan, testMonthlyPlan, testLifetimePlan];

void main() {
  test('describes Play periods, trials, and yearly savings', () {
    expect(describeProPeriod('P1Y'), 'year');
    expect(describeProPeriod('P7D', trial: true), '7-day free trial');
    expect(describeProPeriod(null), isNull);
    expect(proYearlySavingPercent(testYearlyPlan, testMonthlyPlan), 32);
    final trial = subscriptionPlanFromPhases(ProPlanId.yearly, const [
      ProPricingPhase(
        formattedPrice: 'Free',
        priceAmountMicros: 0,
        billingPeriod: 'P7D',
      ),
      ProPricingPhase(
        formattedPrice: '₹799',
        priceAmountMicros: 799000000,
        billingPeriod: 'P1Y',
      ),
    ]);
    expect(trial?.price, '₹799');
    expect(trial?.freeTrialPeriod, 'P7D');
  });

  test('only Yearly may carry a free trial', () {
    const monthlyTrial = ProPlan(
      id: ProPlanId.monthly,
      price: 'â¹49',
      priceAmountMicros: 49000000,
      billingPeriod: 'P1M',
      freeTrialPeriod: 'P7D',
    );
    const yearlyTrial = ProPlan(
      id: ProPlanId.yearly,
      price: 'â¹299',
      priceAmountMicros: 299000000,
      billingPeriod: 'P1Y',
      freeTrialPeriod: 'P7D',
    );
    expect(shouldUseProOffer(null, monthlyTrial), isFalse);
    expect(shouldUseProOffer(testMonthlyPlan, monthlyTrial), isFalse);
    expect(shouldUseProOffer(null, testMonthlyPlan), isTrue);
    expect(shouldUseProOffer(testYearlyPlan, yearlyTrial), isTrue);
    expect(shouldUseProOffer(yearlyTrial, testYearlyPlan), isFalse);
  });

  group('entitlement reconcile', () {
    test('owned purchase unlocks, caches, and mirrors to Kotlin', () async {
      final mirror = RecordingProEntitlementMirror();
      final cache = MemoryProEntitlementCache();
      final pro = testProController(
        billing: FakeProBillingService(owned: true),
        cache: cache,
        mirror: mirror,
      );
      await pro.load();
      expect(pro.active, isTrue);
      expect(cache.unlocked, isTrue);
      expect(mirror.values.last, isTrue);
    });

    test('authoritative empty answer clears a stale cache', () async {
      final cache = MemoryProEntitlementCache(unlocked: true);
      final mirror = RecordingProEntitlementMirror();
      final pro = testProController(cache: cache, mirror: mirror);
      await pro.load();
      expect(pro.active, isFalse);
      expect(cache.unlocked, isFalse);
      expect(mirror.values.last, isFalse);
    });

    test('query error keeps the cached unlock', () async {
      final pro = testProController(
        billing: FakeProBillingService(queryError: 'offline'),
        cache: MemoryProEntitlementCache(unlocked: true),
      );
      await pro.load();
      expect(pro.active, isTrue);
    });

    test(
      'billing unavailable keeps cache and never creates an unlock',
      () async {
        final locked = testProController(
          billing: FakeProBillingService(available: false),
        );
        await locked.load();
        expect(locked.active, isFalse);

        final cached = testProController(
          billing: FakeProBillingService(available: false),
          cache: MemoryProEntitlementCache(unlocked: true),
        );
        await cached.load();
        expect(cached.active, isTrue);
      },
    );

    test('pending does not unlock; purchased acknowledges', () async {
      final billing = FakeProBillingService(plans: _allPlans);
      final pro = testProController(billing: billing);
      await pro.load();

      billing.emit(ProPurchaseState.pending);
      await pumpEventQueue();
      expect(pro.active, isFalse);
      expect(pro.pending, isTrue);

      billing.emit(ProPurchaseState.purchased);
      await pumpEventQueue();
      expect(pro.active, isTrue);
      expect(billing.completed, greaterThan(0));
    });

    test('test unlock skips billing', () async {
      final billing = FakeProBillingService();
      final pro = testProController(billing: billing, testUnlock: true);
      await pro.load();
      expect(pro.active, isTrue);
      expect(
        isProTestingOverrideEnabled(isReleaseMode: true, configured: true),
        isFalse,
      );
    });
  });

  testWidgets('paywall shows three Play plans with Yearly selected first', (
    tester,
  ) async {
    _phone(tester);
    final billing = FakeProBillingService(plans: _allPlans);
    final pro = testProController(billing: billing);
    await tester.pumpWidget(_paywallApp(pro));
    await _openPaywall(tester);

    expect(find.text('Unlock Focus tools'), findsOneWidget);
    expect(find.text('₹799.00'), findsOneWidget);
    expect(find.text('₹99.00'), findsOneWidget);
    expect(find.text('₹1,999.00'), findsOneWidget);
    expect(find.text('SAVE 32%'), findsOneWidget);
    expect(find.text('Pay once. Keep all five tools.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pro-paywall-continue')));
    await tester.pump();
    expect(billing.purchases, [ProPlanId.yearly]);

    billing.emit(ProPurchaseState.canceled);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('pro-plan-lifetime')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pro-plan-lifetime')));
    await tester.pump();
    expect(find.text('Unlock for ₹1,999.00'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pro-paywall-continue')));
    await tester.pump();
    expect(billing.purchases, [ProPlanId.yearly, ProPlanId.lifetime]);
  });

  testWidgets('paywall shows an unavailable state and disables Continue', (
    tester,
  ) async {
    _phone(tester);
    final billing = FakeProBillingService();
    final pro = testProController(billing: billing);
    await tester.pumpWidget(_paywallApp(pro, theme: AppTheme.dark));
    await _openPaywall(tester);

    expect(find.byKey(const ValueKey('pro-plans-unavailable')), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('pro-paywall-continue')),
    );
    expect(button.onPressed, isNull);

    billing.plans = const [testMonthlyPlan];
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('₹99.00'), findsOneWidget);
  });

  testWidgets('pending purchase explains and does not unlock', (tester) async {
    _phone(tester);
    final billing = FakeProBillingService(plans: _allPlans);
    final pro = testProController(billing: billing);
    await tester.pumpWidget(_paywallApp(pro));
    await _openPaywall(tester);
    await tester.tap(find.byKey(const ValueKey('pro-paywall-continue')));
    await tester.pump();

    billing.emit(ProPurchaseState.pending);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Purchase pending'), findsOneWidget);
    expect(pro.active, isFalse);
  });

  testWidgets('a completed purchase shows the unlocked screen', (tester) async {
    _phone(tester);
    final billing = FakeProBillingService(plans: _allPlans);
    final pro = testProController(billing: billing);
    await tester.pumpWidget(_paywallApp(pro));
    await _openPaywall(tester);

    billing.emit(ProPurchaseState.purchased);
    await tester.pumpAndSettle();
    expect(find.text('Focus tools unlocked'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pro-unlocked-open')));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('restore reports none, then unlocks when Play finds one', (
    tester,
  ) async {
    _phone(tester);
    final billing = FakeProBillingService(plans: _allPlans);
    final pro = testProController(billing: billing);
    await tester.pumpWidget(_paywallApp(pro));
    await _openPaywall(tester);
    await tester.tap(find.byKey(const ValueKey('pro-paywall-restore')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No Rooko Pro purchase found'), findsOneWidget);

    billing.owned = true;
    await tester.tap(find.byKey(const ValueKey('pro-paywall-restore')));
    await tester.pumpAndSettle();
    expect(find.text('Focus tools unlocked'), findsOneWidget);
  });

  testWidgets('locked Focus tools show the banner, chips, and locked sheet', (
    tester,
  ) async {
    _phone(tester);
    final pro = testProController(
      billing: FakeProBillingService(plans: _allPlans),
    );
    await tester.pumpWidget(_focusToolsApp(pro));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('focus-tools-pro-banner')),
      findsOneWidget,
    );
    expect(find.byType(ProLockChip), findsNWidgets(5));

    await tester.tap(find.byKey(const ValueKey('focus-tools-sleep-routine')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('locked-tool-sheet-sleepRoutine')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('locked-tool-see-plans')));
    await tester.pumpAndSettle();
    expect(find.text('Unlock Focus tools'), findsOneWidget);
  });

  testWidgets('active Pro hides the banner and chips', (tester) async {
    _phone(tester);
    final pro = testProController(billing: FakeProBillingService(owned: true));
    await tester.pumpWidget(_focusToolsApp(pro));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('focus-tools-pro-banner')), findsNothing);
    expect(find.byType(ProLockChip), findsNothing);
  });

  testWidgets('paywall fits at 200% text on a short screen', (tester) async {
    _phone(tester);
    tester.view
      ..physicalSize = const Size(432, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pro = testProController(
      billing: FakeProBillingService(plans: _allPlans),
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: _paywallApp(pro),
      ),
    );
    await _openPaywall(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('pro-paywall-continue')), findsOneWidget);
  });
}
