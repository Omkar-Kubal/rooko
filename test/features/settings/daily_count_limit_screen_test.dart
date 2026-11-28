import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/core/platform/daily_count_limit_platform.dart';
import 'package:rooko/features/settings/daily_count_limit_screen.dart';

class FakeLimitPlatform implements DailyCountLimitPlatform {
  FakeLimitPlatform(this.snapshot);
  DailyCountLimitSnapshot snapshot;
  int unblocks = 0;
  bool accessibilitySettingsOpened = false;
  @override
  Future<DailyCountLimitSnapshot> getSnapshot() async => snapshot;
  @override
  Future<void> saveConfig(bool enabled, int limit) async {
    snapshot = snapshot.copyWith(enabled: enabled, limit: limit);
  }

  @override
  Future<void> setEnabled(bool enabled) async =>
      saveConfig(enabled, snapshot.limit);
  @override
  Future<void> setDisclosureConsent(bool accepted) async {
    snapshot = snapshot.copyWith(disclosureAccepted: accepted);
  }

  @override
  Future<void> unblockForToday() async {
    unblocks++;
  }

  @override
  Future<bool> openAccessibilitySettings() async {
    accessibilitySettingsOpened = true;
    return true;
  }
}

void main() {
  testWidgets('reached limit offers unblock with confirmation', (tester) async {
    final platform = FakeLimitPlatform(
      const DailyCountLimitSnapshot(
        enabled: true,
        limit: 100,
        disclosureAccepted: true,
        trackingConsent: true,
        accessibilityEnabled: true,
        serviceOperational: true,
        total: 100,
        status: DailyCountLimitStatus.reached,
        targets: <String, DailyCountLimitTarget>{},
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DailyCountLimitScreen(platform: platform)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Limit reached'), findsWidgets);
    expect(find.text('Feeds paused'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Unblock for today'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unblock for today'));
    await tester.pumpAndSettle();
    expect(platform.unblocks, 0);
    await tester.tap(find.text('Unblock until midnight'));
    await tester.pumpAndSettle();
    expect(platform.unblocks, 1);
  });

  testWidgets(
    'consent decline leaves limit off and consent acceptance refreshes status',
    (tester) async {
      final platform = FakeLimitPlatform(
        const DailyCountLimitSnapshot(
          enabled: false,
          limit: 100,
          disclosureAccepted: false,
          trackingConsent: false,
          accessibilityEnabled: false,
          serviceOperational: false,
          total: null,
          status: DailyCountLimitStatus.disabled,
          targets: <String, DailyCountLimitTarget>{},
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DailyCountLimitScreen(platform: platform)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(platform.snapshot.disclosureAccepted, false);
      expect(platform.snapshot.enabled, false);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agree and continue'));
      await tester.pumpAndSettle();
      expect(platform.snapshot.disclosureAccepted, true);
      expect(
        find.text('Set up Rooko tracking before enabling this limit.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('overlay failure has its own unavailable explanation', (
    tester,
  ) async {
    final platform = FakeLimitPlatform(
      const DailyCountLimitSnapshot(
        enabled: true,
        limit: 100,
        disclosureAccepted: true,
        trackingConsent: true,
        accessibilityEnabled: true,
        serviceOperational: true,
        total: 100,
        status: DailyCountLimitStatus.pauseUnavailable,
        targets: <String, DailyCountLimitTarget>{},
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DailyCountLimitScreen(platform: platform)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Today’s count is unavailable.'), findsNothing);
    expect(find.text('Pause is unavailable on this screen.'), findsOneWidget);
  });

  testWidgets(
    'returning with Accessibility granted enables the consented limit',
    (tester) async {
      final platform = FakeLimitPlatform(
        const DailyCountLimitSnapshot(
          enabled: false,
          limit: 100,
          disclosureAccepted: true,
          trackingConsent: true,
          accessibilityEnabled: false,
          serviceOperational: false,
          total: 0,
          status: DailyCountLimitStatus.disabled,
          targets: <String, DailyCountLimitTarget>{},
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DailyCountLimitScreen(platform: platform)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(platform.accessibilitySettingsOpened, true);
      expect(platform.snapshot.enabled, false);

      platform.snapshot = const DailyCountLimitSnapshot(
        enabled: false,
        limit: 100,
        disclosureAccepted: true,
        trackingConsent: true,
        accessibilityEnabled: true,
        serviceOperational: true,
        total: 0,
        status: DailyCountLimitStatus.disabled,
        targets: <String, DailyCountLimitTarget>{},
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(platform.snapshot.enabled, true);
    },
  );

  DailyCountLimitSnapshot activeSnapshot({
    required int total,
    required DailyCountLimitStatus status,
  }) => DailyCountLimitSnapshot(
    enabled: true,
    limit: 100,
    disclosureAccepted: true,
    trackingConsent: true,
    accessibilityEnabled: true,
    serviceOperational: true,
    total: total,
    status: status,
    targets: const <String, DailyCountLimitTarget>{
      'instagram': DailyCountLimitTarget(
        selected: true,
        available: true,
        installed: true,
        estimated: true,
        count: 41,
      ),
      'youtube': DailyCountLimitTarget(
        selected: true,
        available: true,
        installed: true,
        estimated: true,
        count: 23,
      ),
    },
  );

  Future<void> pumpSheet(
    WidgetTester tester,
    FakeLimitPlatform platform,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DailyCountLimitScreen(platform: platform)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('below the limit shows progress, per-app counts, and stepper', (
    tester,
  ) async {
    final platform = FakeLimitPlatform(
      activeSnapshot(total: 64, status: DailyCountLimitStatus.below),
    );
    await pumpSheet(tester, platform);

    expect(find.text('64'), findsOneWidget);
    expect(find.text('/ 100'), findsOneWidget);
    expect(find.text('36 left today'), findsOneWidget);
    final bar = tester.getSize(find.byType(FractionallySizedBox));
    final track = tester.getSize(
      find.ancestor(
        of: find.byType(FractionallySizedBox),
        matching: find.byType(Stack),
      ),
    );
    expect(track.width, greaterThan(300));
    expect(bar.width, closeTo(track.width * 0.64, 1));
    expect(find.text('Resets at midnight'), findsOneWidget);
    expect(find.text('Instagram Reels'), findsOneWidget);
    expect(find.text('YouTube Shorts'), findsOneWidget);
    expect(find.text('41'), findsOneWidget);
    expect(find.text('23'), findsOneWidget);
    expect(find.text('Unblock for today'), findsNothing);
    expect(find.text('Feeds paused'), findsNothing);

    await tester.tap(find.byTooltip('Increase limit by 10'));
    await tester.pumpAndSettle();
    expect(platform.snapshot.limit, 110);
    await tester.tap(find.byTooltip('Decrease limit by 10'));
    await tester.pumpAndSettle();
    expect(platform.snapshot.limit, 100);
  });

  testWidgets('keeping feeds paused does not unblock', (tester) async {
    final platform = FakeLimitPlatform(
      activeSnapshot(total: 112, status: DailyCountLimitStatus.reached),
    );
    await pumpSheet(tester, platform);
    await tester.scrollUntilVisible(
      find.text('Unblock for today'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unblock for today'));
    await tester.pumpAndSettle();
    expect(find.text('Unblock for today?'), findsOneWidget);
    await tester.tap(find.text('Keep feeds paused'));
    await tester.pumpAndSettle();
    expect(platform.unblocks, 0);
    expect(find.text('Unblock for today?'), findsNothing);
    expect(find.text('Unblock for today'), findsOneWidget);
  });

  testWidgets('unblocked day explains the limit returns tomorrow', (
    tester,
  ) async {
    final platform = FakeLimitPlatform(
      activeSnapshot(total: 128, status: DailyCountLimitStatus.unblocked),
    );
    await pumpSheet(tester, platform);
    expect(find.text('Unblocked for today'), findsOneWidget);
    expect(find.text('Feeds open until midnight'), findsOneWidget);
    expect(find.text('Back on tomorrow'), findsOneWidget);
    expect(find.text('Unblock for today'), findsNothing);
  });

  testWidgets('reached sheet fits at 200% text without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final platform = FakeLimitPlatform(
      activeSnapshot(total: 112, status: DailyCountLimitStatus.reached),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(412, 915),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(body: DailyCountLimitScreen(platform: platform)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Unblock for today'), 200);
    expect(find.text('Unblock for today'), findsOneWidget);
  });
}
