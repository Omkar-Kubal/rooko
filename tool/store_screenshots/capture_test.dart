import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/core/design_system/app_theme.dart';
import 'package:rooko/core/models/progress.dart';
import 'package:rooko/core/platform/tracking_platform.dart';
import 'package:rooko/features/onboarding/onboarding_screens.dart';
import 'package:rooko/features/progress/progress_calendar.dart';
import 'package:rooko/features/today/today_home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _captureKey = ValueKey('store-campaign');
const _output = 'build/store_screenshots';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final fonts = FontLoader('Google Sans');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      fonts.addFont(rootBundle.load('assets/fonts/GoogleSans-$weight.ttf'));
    }
    await fonts.load();
  });

  Future<void> setup(WidgetTester tester) async {
    debugPrint('CAPTURE setup');
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'rooko_selected_supported_apps': ['instagram', 'youtube'],
    });
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> mount(
    WidgetTester tester, {
    required String headline,
    required Widget screen,
    bool dark = false,
  }) async {
    debugPrint('CAPTURE mounting $headline');
    await tester.pumpWidget(
      StoreCampaign(headline: headline, dark: dark, screen: screen),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    debugPrint('CAPTURE mounted $headline');
    expect(tester.takeException(), isNull);
  }

  Future<void> save(WidgetTester tester, String name) async {
    debugPrint('CAPTURE saving $name');
    await tester.pump();
    expect(tester.takeException(), isNull);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_captureKey),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 3);
      debugPrint('CAPTURE image $name');
      expect(image.width, 1080);
      expect(image.height, 1920);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      debugPrint('CAPTURE bytes $name');
      Directory(_output).createSync(recursive: true);
      File('$_output/$name.rgba').writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
    debugPrint('CAPTURE saved $name');
  }

  testWidgets('01 Today daily count', (tester) async {
    await setup(tester);
    await mount(
      tester,
      headline: 'See your daily count',
      screen: TodayHomeScreen(trackingPlatform: DemoTrackingPlatform()),
    );
    expect(find.text('34'), findsOneWidget);
    expect(find.text('Reels and Shorts counted today'), findsOneWidget);
    await save(tester, '01-daily-count');
  });

  testWidgets('02 Progress Day', (tester) async {
    await setup(tester);
    await mount(
      tester,
      headline: 'See when it adds up',
      screen: TodayHomeScreen(trackingPlatform: DemoTrackingPlatform()),
    );
    await tester.tap(find.byKey(const ValueKey('top-nav-progress')));
    await tester.pumpAndSettle();
    expect(find.text('Time spent'), findsOneWidget);
    expect(find.text('34'), findsWidgets);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -170));
    await tester.pumpAndSettle();
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('YouTube Shorts'), findsOneWidget);
    await save(tester, '02-progress-day');
  });

  testWidgets('03 Progress Week', (tester) async {
    await setup(tester);
    await mount(
      tester,
      headline: 'Find your weekly pattern',
      screen: TodayHomeScreen(trackingPlatform: DemoTrackingPlatform()),
    );
    await tester.tap(find.byKey(const ValueKey('top-nav-progress')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Previous period'));
    await tester.pumpAndSettle();
    expect(find.text('Reels and Shorts this week'), findsOneWidget);
    await save(tester, '03-progress-week');
  });

  testWidgets('04 illustrative counter preview', (tester) async {
    await setup(tester);
    await mount(
      tester,
      headline: 'Preview the optional counter',
      dark: true,
      screen: CounterPreviewScreen(onContinue: () {}),
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Show next example'));
      await tester.pumpAndSettle();
    }
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('An example of the count'), findsOneWidget);
    await save(tester, '04-counter-preview');
  });

  testWidgets('05 choose apps in Settings', (tester) async {
    await setup(tester);
    await mount(
      tester,
      headline: 'Choose your feeds',
      screen: TodayHomeScreen(trackingPlatform: DemoTrackingPlatform()),
    );
    await tester.tap(find.byKey(const ValueKey('top-nav-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apps'));
    await tester.pumpAndSettle();
    expect(find.text('Select apps to track'), findsOneWidget);
    await save(tester, '05-choose-feeds');
  });

  testWidgets('06 privacy explanation', (tester) async {
    await setup(tester);
    await mount(
      tester,
      headline: 'Your content isn’t saved',
      dark: true,
      screen: PermissionExplanationScreen(
        selectedAppIds: const {'instagram', 'youtube'},
        onBack: () {},
        onContinue: () {},
        onPrivacyPolicy: () {},
      ),
    );
    expect(find.textContaining('Posts, messages, images'), findsOneWidget);
    await save(tester, '06-privacy');
  });

  testWidgets('07 optional access controls', (tester) async {
    await setup(tester);
    await mount(
      tester,
      headline: 'Access is your choice',
      screen: AccessUnavailableScreen(
        trackingSnapshot: DemoTrackingPlatform().snapshot,
        floatingCounterOptIn: false,
        overlayPermissionGranted: false,
        onBack: () {},
        onContinue: () {},
        onOpenSettings: () {},
        onRequestOverlay: () {},
        onWhyAccess: () {},
      ),
    );
    expect(find.text('Accessibility'), findsOneWidget);
    expect(find.text('Floating counter'), findsOneWidget);
    await save(tester, '07-access-choice');
  });

  testWidgets('08 appearance selector', (tester) async {
    await setup(tester);
    await mount(
      tester,
      headline: 'Light, Dark, AMOLED',
      dark: true,
      screen: TodayHomeScreen(
        trackingPlatform: DemoTrackingPlatform(),
        appearance: AppAppearance.dark,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('top-nav-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('appearance-open-button')));
    await tester.pumpAndSettle();
    expect(find.text('AMOLED'), findsOneWidget);
    await save(tester, '08-appearance');
  });
}

class StoreCampaign extends StatelessWidget {
  const StoreCampaign({
    super.key,
    required this.headline,
    required this.screen,
    required this.dark,
  });

  final String headline;
  final Widget screen;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final background = dark ? const Color(0xff080808) : const Color(0xfff3f3f3);
    final foreground = dark ? Colors.white : Colors.black;
    final theme = dark ? AppTheme.dark : AppTheme.light;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: _captureKey,
        child: SizedBox(
          width: 360,
          height: 640,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(child: ColoredBox(color: background)),
              Positioned(
                top: -55,
                right: -35,
                width: 180,
                height: 180,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xff252525)
                        : const Color(0xffe2e2e2),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                top: 15,
                left: 19,
                right: 79,
                child: Text(
                  headline,
                  maxLines: 2,
                  style: TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 26,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ),
              Positioned(
                top: 13,
                right: 17,
                width: 56,
                height: 56,
                child: Image.asset('assets/rook/rook-app-logo-transparent.png'),
              ),
              if (headline == 'See your daily count' ||
                  headline == 'See when it adds up' ||
                  headline == 'Find your weekly pattern')
                Positioned(
                  top: 70,
                  left: 20,
                  child: Text(
                    'ILLUSTRATIVE DATA',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: foreground.withValues(alpha: 0.65),
                    ),
                  ),
                ),
              Positioned(
                top: 87,
                bottom: 8,
                left: 10,
                right: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: dark ? 0.5 : 0.16,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: ColoredBox(
                      color: dark ? Colors.black : Colors.white,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: SizedBox(
                          width: 400,
                          height: 650,
                          child: MaterialApp(
                            debugShowCheckedModeBanner: false,
                            theme: theme,
                            builder: (context, child) => MediaQuery(
                              data: MediaQuery.of(context)
                                  .copyWith(disableAnimations: true),
                              child: child!,
                            ),
                            home: screen,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DemoTrackingPlatform implements TrackingPlatform {
  DemoTrackingPlatform();

  TrackingSnapshot get snapshot => TrackingSnapshot(
    serviceEnabled: true,
    serviceOperational: true,
    consentAcknowledged: true,
    debugCountingEnabled: true,
    checkedAtMillis: DateTime.now().millisecondsSinceEpoch,
    localDate: DateTime.now().toIso8601String().substring(0, 10),
    apps: const {
      'instagram': AppTrackingSnapshot(
        appId: 'instagram',
        selected: true,
        installed: true,
        versionName: '455.0.0.51.72',
        profileAvailable: false,
        debugProfileAvailable: true,
        confidence: TrackingConfidence.estimated,
        confirmedCount: 0,
        estimatedCount: 19,
      ),
      'youtube': AppTrackingSnapshot(
        appId: 'youtube',
        selected: true,
        installed: true,
        versionName: '21.45.82',
        profileAvailable: false,
        debugProfileAvailable: true,
        confidence: TrackingConfidence.estimated,
        confirmedCount: 0,
        estimatedCount: 15,
      ),
    },
  );

  @override
  Future<TrackingSnapshot> getSnapshot(Set<String> appIds) async => snapshot;

  @override
  Future<ProgressRange> queryProgress(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final today = DateTime.now();
    final date = DateTime(today.year, today.month, today.day);
    final lastMonday = ProgressCalendar.startOfWeek(date)
        .subtract(const Duration(days: 7));
    final days = <ProgressDay>[_day(date, 19, 15, observedMinutes: 18)];
    const totals = [68, 59, 52, 46, 41, 37, 34];
    for (var i = 0; i < 7; i++) {
      final total = totals[i];
      days.add(
        _day(
          ProgressCalendar.addDays(lastMonday, i),
          total ~/ 2,
          total - total ~/ 2,
        ),
      );
    }
    return ProgressRange(
      checkedAtMillis: 0,
      days: days
          .where(
            (day) =>
                !day.localDate.isBefore(startDate) &&
                !day.localDate.isAfter(endDate),
          )
          .toList(),
    );
  }

  ProgressDay _day(
    DateTime date,
    int instagram,
    int youtube, {
    int? observedMinutes,
  }) {
    final count = instagram + youtube;
    final hours = List<int>.filled(24, 0);
    if (observedMinutes != null) {
      hours[8] = 3;
      hours[10] = 4;
      hours[12] = 5;
      hours[15] = 6;
      hours[18] = 7;
      hours[20] = 9;
    }
    final countedTimes = <ProgressCountTime>[];
    for (var hour = 0; hour < hours.length; hour++) {
      for (var item = 0; item < hours[hour]; item++) {
        final local = DateTime.utc(
          date.year,
          date.month,
          date.day,
          hour,
          5 + item * 5,
        );
        countedTimes.add(
          ProgressCountTime(
            appId: countedTimes.length < instagram ? 'instagram' : 'youtube',
            wallClockMillis: local.millisecondsSinceEpoch - 19800 * 1000,
            offsetSeconds: 19800,
          ),
        );
      }
    }
    assert(observedMinutes == null || countedTimes.length == count);
    return ProgressDay(
      localDate: date,
      timeZoneId: 'Asia/Kolkata',
      offsetSeconds: 19800,
      coverage: ProgressCoverage.partial,
      coverageReason: null,
      lastDetectionAtMillis: 0,
      hourlyCounts: hours,
      countedTimes: countedTimes,
      hasHourlyBreakdown: observedMinutes != null,
      observedFeedDurationMillis: observedMinutes == null
          ? null
          : observedMinutes * 60000,
      apps: [_appTotal('instagram', instagram), _appTotal('youtube', youtube)],
    );
  }

  ProgressAppTotal _appTotal(String id, int count) => ProgressAppTotal(
    appId: id,
    confirmedCount: 0,
    estimatedCount: count,
    correctionDelta: 0,
    adjustedConfirmedCount: 0,
    correctionCount: 0,
    pendingUndoCorrectionId: null,
  );

  @override
  Future<void> setSelectedApps(Set<String> appIds) async {}
  @override
  Future<void> setConsentAcknowledged(bool acknowledged) async {}
  @override
  Future<void> setBubbleEnabled(bool enabled) async {}
  @override
  Future<bool> openOverlaySettings() async => false;
  @override
  Future<bool> openAccessibilitySettings() async => false;
  @override
  Future<bool> openSupportedApp(String appId) async => false;
  @override
  Future<bool> openSupportedAppSettings(String appId) async => false;
  @override
  Future<bool> openSupportEmail(SupportEmailKind kind) async => false;
  @override
  Future<ProgressCorrection> addCorrection({
    required String localDate,
    required String appId,
    required int delta,
    String? reason,
  }) => throw UnimplementedError();
  @override
  Future<ProgressCorrection> undoCorrection(String correctionId) =>
      throw UnimplementedError();
}
