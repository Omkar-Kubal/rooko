import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rooko/app.dart';
import 'package:rooko/core/design_system/app_colors.dart';
import 'package:rooko/core/design_system/app_icons.dart';
import 'package:rooko/core/design_system/app_theme.dart';
import 'package:rooko/core/models/progress.dart';
import 'package:rooko/core/platform/tracking_platform.dart';
import 'package:rooko/features/settings/settings_screen.dart';
import 'package:rooko/features/settings/focus_tool_sheet_header.dart';
import 'package:rooko/core/pro/pro_billing_service.dart';
import 'package:rooko/core/pro/pro_controller.dart';

import '../../support/fake_pro_billing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Pause for payment', () {
    FakeSettingsPlatform running() => FakeSettingsPlatform()
      ..snapshot = _snapshot(serviceEnabled: true, serviceOperational: true);

    testWidgets('row shows only while the service runs, with no Pro crown', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final platform = FakeSettingsPlatform();
      await _pumpSettings(tester, platform);
      expect(
        find.byKey(const ValueKey('settings-payment-pause')),
        findsNothing,
      );

      platform.snapshot = _snapshot(
        serviceEnabled: true,
        serviceOperational: true,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('settings-payment-pause'));
      expect(row, findsOneWidget);
      expect(find.text('Pause for payment'), findsOneWidget);
      expect(
        find
            .descendant(of: row, matching: find.byType(AppIcon))
            .evaluate()
            .where((e) => (e.widget as AppIcon).icon == AppIcons.crown),
        isEmpty,
      );
    });

    testWidgets('first pause explains, asks permission, then pauses', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final platform = running();
      await _pumpSettings(tester, platform);

      await tester.tap(find.byKey(const ValueKey('settings-payment-pause')));
      await tester.pumpAndSettle();
      expect(
        find.text('Rooko can remind you to turn tracking back on.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('payment-pause-continue')));
      await tester.pumpAndSettle();
      expect(platform.paymentPauseCalls, ['permission', 'pause']);

      // The reason is shown once; later pauses go straight through.
      await tester.tap(find.byKey(const ValueKey('settings-payment-pause')));
      await tester.pumpAndSettle();
      expect(platform.paymentPauseCalls, ['permission', 'pause', 'pause']);
    });

    testWidgets('declined permission still pauses', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final platform = running()..grantNotifications = false;
      await _pumpSettings(tester, platform);
      await tester.tap(find.byKey(const ValueKey('settings-payment-pause')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('payment-pause-continue')));
      await tester.pumpAndSettle();
      expect(platform.paymentPauseCalls, ['permission', 'pause']);
    });

    testWidgets('Not now pauses without asking', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final platform = running();
      await _pumpSettings(tester, platform);
      await tester.tap(find.byKey(const ValueKey('settings-payment-pause')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('payment-pause-not-now')));
      await tester.pumpAndSettle();
      expect(platform.paymentPauseCalls, ['pause']);
    });

    testWidgets('row fits 200% text', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await _pumpSettings(tester, running(), textScale: 2);
      expect(
        find.byKey(const ValueKey('settings-payment-pause')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('opens Focus tools and the Creator shelf from Settings', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpSettings(tester, FakeSettingsPlatform());

    expect(find.text('5 tools'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('settings-focus-tools-open')));
    await tester.pumpAndSettle();
    expect(find.text('Focus tools'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('focus-tools-creator-shelf')));
    await tester.pumpAndSettle();

    expect(find.text('Creator shelf'), findsNWidgets(2));
    expect(find.text('No creators saved yet.'), findsOneWidget);
  });

  group('Focus tools hard paywall', () {
    testWidgets('without Pro, Focus tools opens the paywall, not the list', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final pro = testProController(billing: FakeProBillingService());
      await pro.load();
      await _pumpSettings(tester, FakeSettingsPlatform(), pro: pro);

      await tester.tap(find.byKey(const ValueKey('settings-focus-tools')));
      await tester.pumpAndSettle();
      expect(find.text('Unlock Focus tools'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('focus-tools-creator-shelf')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('pro-paywall-close')));
      await tester.pumpAndSettle();
      expect(find.text('Unlock Focus tools'), findsNothing);
      expect(
        find.byKey(const ValueKey('focus-tools-creator-shelf')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('settings-focus-tools')),
        findsOneWidget,
      );
    });

    testWidgets('unlocking then Open Focus tools lands on the tool list', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final billing = FakeProBillingService();
      final pro = testProController(billing: billing);
      await pro.load();
      await _pumpSettings(tester, FakeSettingsPlatform(), pro: pro);

      await tester.tap(find.byKey(const ValueKey('settings-focus-tools')));
      await tester.pumpAndSettle();
      billing.emit(ProPurchaseState.purchased);
      await tester.pumpAndSettle();
      expect(find.text('Focus tools unlocked'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('pro-unlocked-open')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('focus-tools-creator-shelf')),
        findsOneWidget,
      );
    });

    testWidgets('with Pro, Focus tools opens the list directly', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final pro = testProController(testUnlock: true);
      await pro.load();
      await _pumpSettings(tester, FakeSettingsPlatform(), pro: pro);

      await tester.tap(find.byKey(const ValueKey('settings-focus-tools')));
      await tester.pumpAndSettle();
      expect(find.text('Unlock Focus tools'), findsNothing);
      expect(
        find.byKey(const ValueKey('focus-tools-creator-shelf')),
        findsOneWidget,
      );
    });
  });

  testWidgets('the whole Focus tools row opens without a tap highlight', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpSettings(tester, FakeSettingsPlatform());

    final tile = tester.widget<ListTile>(
      find.byKey(const ValueKey('settings-focus-tools')),
    );
    expect(tile.onTap, isNotNull);
    expect(
      find.byKey(const ValueKey('settings-focus-tools-open')),
      findsOneWidget,
    );
    final rowTheme = Theme.of(
      tester.element(find.byKey(const ValueKey('settings-focus-tools'))),
    );
    expect(rowTheme.splashFactory, NoSplash.splashFactory);
    expect(rowTheme.highlightColor, Colors.transparent);

    await tester.tap(find.byKey(const ValueKey('settings-focus-tools')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('focus-tools-creator-shelf')),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-focus-tools-open')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('focus-tools-creator-shelf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('focus-tools-hashtag-shelf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('focus-tools-youtube-shelf')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('focus-tools-sleep-routine')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('focus-tools-purposeful-launch')),
      findsNothing,
    );
  });

  testWidgets('Focus tools title shows an accessible Pro crown', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpSettings(tester, FakeSettingsPlatform());

    final row = tester.widget<ListTile>(
      find.byKey(const ValueKey('settings-focus-tools')),
    );
    expect(row.onTap, isNotNull);
    expect(
      find.byKey(const ValueKey('settings-focus-tools-pro-crown')),
      findsOneWidget,
    );
    final crown = tester.widget<AppIcon>(
      find.byKey(const ValueKey('settings-focus-tools-pro-crown')),
    );
    expect(crown.icon, AppIcons.crown);
    expect(crown.semanticLabel, 'Rooko Pro');
    expect(crown.color, AppColors.proGoldLight);
    expect(
      find.byKey(const ValueKey('settings-focus-tools-open')),
      findsOneWidget,
    );
  });

  testWidgets('Focus tools crown fits at 200% text', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpSettings(
      tester,
      FakeSettingsPlatform(),
      viewSize: const Size(432, 640),
      textScale: 2,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('settings-focus-tools-pro-crown')),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('settings-focus-tools-pro-crown')),
      findsOneWidget,
    );
  });

  testWidgets('Pro crown uses bright gold in Dark and AMOLED', (tester) async {
    for (final theme in [AppTheme.dark, AppTheme.amoledBlack]) {
      SharedPreferences.setMockInitialValues({});
      await _pumpSettings(tester, FakeSettingsPlatform(), theme: theme);
      final crown = tester.widget<AppIcon>(
        find.byKey(const ValueKey('settings-focus-tools-pro-crown')),
      );
      expect(crown.color, AppColors.proGoldDark);
    }
  });

  testWidgets('Accessibility row opens from its title', (tester) async {
    final platform = FakeSettingsPlatform();
    await _pumpSettings(tester, platform);

    await tester.tap(find.text('Accessibility access'));
    await tester.pumpAndSettle();
    expect(platform.accessibilitySettingsCalls, 1);
  });

  testWidgets('Apps chevron remains part of the row tap target', (
    tester,
  ) async {
    await _pumpSettings(tester, FakeSettingsPlatform());

    await tester.tap(find.byKey(const ValueKey('settings-apps-open')));
    await tester.pumpAndSettle();
    expect(find.text('Select apps to track'), findsOneWidget);
  });

  testWidgets('Appearance row opens from its title', (tester) async {
    await _pumpSettings(tester, FakeSettingsPlatform());
    await tester.ensureVisible(find.text('Appearance'));

    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(find.text('AMOLED'), findsOneWidget);
  });

  testWidgets('Focus tools row icons use their app accents', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpSettings(tester, FakeSettingsPlatform());
    await tester.tap(find.byKey(const ValueKey('settings-focus-tools-open')));
    await tester.pumpAndSettle();

    final expected = <String, Color>{
      'focus-tools-creator-shelf': AppColors.instagramPinkLight,
      'focus-tools-hashtag-shelf': AppColors.instagramPinkLight,
      'focus-tools-youtube-shelf': AppColors.youtubeRedLight,
      'focus-tools-sleep-routine': AppColors.focusCombinedLight,
      'focus-tools-daily-count-limit': AppColors.focusCombinedLight,
    };
    for (final entry in expected.entries) {
      final row = tester.widget<ListTile>(find.byKey(ValueKey(entry.key)));
      expect((row.leading! as AppIcon).color, entry.value);
      expect((row.trailing! as AppIcon).color, entry.value);
    }
  });

  testWidgets('opens the Hashtag shelf from Focus tools', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpSettings(tester, FakeSettingsPlatform());

    await tester.tap(find.byKey(const ValueKey('settings-focus-tools-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('focus-tools-hashtag-shelf')));
    await tester.pumpAndSettle();

    expect(find.text('Hashtag shelf'), findsNWidgets(2));
    expect(find.text('No hashtags saved yet.'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Focus tools'), findsOneWidget);
  });

  testWidgets('opens YouTube shelf directly from Focus tools', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpSettings(tester, FakeSettingsPlatform());

    await tester.tap(find.byKey(const ValueKey('settings-focus-tools-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('focus-tools-youtube-shelf')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('youtube-search-field')), findsOneWidget);
    expect(find.text('No destinations saved yet.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('focus-tool-sheet-close')));
    await tester.pumpAndSettle();
    expect(find.text('Focus tools'), findsOneWidget);
  });

  testWidgets(
    'Focus tool shelves fit their content without empty sheet space',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await _pumpSettings(tester, FakeSettingsPlatform());
      await tester.tap(find.byKey(const ValueKey('settings-focus-tools-open')));
      await tester.pumpAndSettle();

      for (final key in [
        'focus-tools-creator-shelf',
        'focus-tools-hashtag-shelf',
        'focus-tools-youtube-shelf',
      ]) {
        final entry = find.byKey(ValueKey(key));
        await tester.ensureVisible(entry);
        await tester.tap(entry);
        await tester.pumpAndSettle();
        final sheet = find.byType(BottomSheet);
        final scrollable = tester.state<ScrollableState>(
          find.descendant(of: sheet, matching: find.byType(Scrollable)).first,
        );
        if (scrollable.position.maxScrollExtent < 1) {
          expect(
            tester.getTopLeft(find.byType(FocusToolSheetHeader)).dy,
            greaterThan(0.1 * 960),
            reason: key,
          );
        }
        await tester.tap(find.byKey(const ValueKey('focus-tool-sheet-close')));
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('Focus pause sheets cap height and keep controls scrollable', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const sleepChannel = MethodChannel('com.heykakaa.rooko/sleep_routine_v1');
    const limitChannel = MethodChannel(
      'com.heykakaa.rooko/daily_count_limit_v1',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      sleepChannel,
      (call) async => <String, Object?>{
        'schedule': <String, Object?>{'enabled': false},
        'disclosureAccepted': false,
        'accessibilityEnabled': true,
        'serviceOperational': true,
        'status': 'disabled',
        'targets': <String, Object?>{},
      },
    );
    messenger.setMockMethodCallHandler(
      limitChannel,
      (call) async => <String, Object?>{
        'enabled': false,
        'limit': 100,
        'disclosureAccepted': false,
        'trackingConsent': true,
        'accessibilityEnabled': true,
        'serviceOperational': true,
        'total': 0,
        'status': 'disabled',
        'targets': <String, Object?>{},
      },
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(sleepChannel, null);
      messenger.setMockMethodCallHandler(limitChannel, null);
    });
    await _pumpSettings(tester, FakeSettingsPlatform());
    await tester.tap(find.byKey(const ValueKey('settings-focus-tools-open')));
    await tester.pumpAndSettle();

    for (final key in [
      'focus-tools-sleep-routine',
      'focus-tools-daily-count-limit',
    ]) {
      final entry = find.byKey(ValueKey(key));
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: key);
      final sheet = find.byType(BottomSheet);
      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: sheet, matching: find.byType(Scrollable)).first,
      );
      final headerTop = tester.getTopLeft(find.byType(FocusToolSheetHeader)).dy;
      expect(headerTop, greaterThanOrEqualTo(0), reason: key);
      if (headerTop < 0.1 * 960) {
        expect(
          scrollable.position.maxScrollExtent,
          greaterThan(0),
          reason: key,
        );
      }
      await tester.tap(find.byKey(const ValueKey('focus-tool-sheet-close')));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Focus tool sheets scroll at 200% text on a short screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const sleepChannel = MethodChannel('com.heykakaa.rooko/sleep_routine_v1');
    const limitChannel = MethodChannel(
      'com.heykakaa.rooko/daily_count_limit_v1',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      sleepChannel,
      (call) async => <String, Object?>{
        'schedule': <String, Object?>{'enabled': false},
        'disclosureAccepted': false,
        'accessibilityEnabled': true,
        'serviceOperational': true,
        'status': 'disabled',
        'targets': <String, Object?>{},
      },
    );
    messenger.setMockMethodCallHandler(
      limitChannel,
      (call) async => <String, Object?>{
        'enabled': false,
        'limit': 100,
        'disclosureAccepted': false,
        'trackingConsent': true,
        'accessibilityEnabled': true,
        'serviceOperational': true,
        'total': 0,
        'status': 'disabled',
        'targets': <String, Object?>{},
      },
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(sleepChannel, null);
      messenger.setMockMethodCallHandler(limitChannel, null);
    });
    await _pumpSettings(
      tester,
      FakeSettingsPlatform(),
      viewSize: const Size(432, 640),
      textScale: 2,
    );
    await tester.tap(find.byKey(const ValueKey('settings-focus-tools-open')));
    await tester.pumpAndSettle();

    for (final key in [
      'focus-tools-creator-shelf',
      'focus-tools-hashtag-shelf',
      'focus-tools-youtube-shelf',
      'focus-tools-sleep-routine',
      'focus-tools-daily-count-limit',
    ]) {
      final entry = find.byKey(ValueKey(key));
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: key);
      final sheet = find.byType(BottomSheet);
      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: sheet, matching: find.byType(Scrollable)).first,
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0), reason: key);
      await tester.drag(
        find.descendant(of: sheet, matching: find.byType(Scrollable)).first,
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, greaterThan(0), reason: key);
      await tester.tap(find.byKey(const ValueKey('focus-tool-sheet-close')));
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
    'shows settings groups and marks unfinished actions unavailable',
    (tester) async {
      final platform = FakeSettingsPlatform();
      await _pumpSettings(tester, platform);

      expect(find.text('Apps'), findsOneWidget);
      expect(find.text('Accessibility access'), findsOneWidget);
      expect(find.text('Floating counter'), findsOneWidget);
      expect(
        find.text(
          'The counter shows the shared daily total across selected apps.',
        ),
        findsNothing,
      );
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('LIMITS'), findsNothing);
      expect(find.text('Set a limit'), findsNothing);
      expect(find.text('Notifications'), findsNothing);
      expect(find.text('Battery optimization'), findsNothing);
      expect(find.text('Text-key counter test'), findsNothing);
      expect(find.textContaining('debug test'), findsNothing);
      expect(find.textContaining('estimated'), findsNothing);
      expect(find.textContaining('partial'), findsNothing);
      expect(find.textContaining('confirmed'), findsNothing);

      expect(find.text('Export data'), findsNothing);
      expect(find.text('Delete local data'), findsNothing);
      expect(find.text('Help & diagnostics'), findsNothing);
      expect(find.text('Help & Feedback'), findsOneWidget);
      for (final text in ['Rooko', 'Version 1.0.0', 'Privacy Policy']) {
        await tester.scrollUntilVisible(
          find.text(text),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(text), findsOneWidget);
      }
    },
  );

  testWidgets('floating counter shows overlay access status when enabled', (
    tester,
  ) async {
    final platform = FakeSettingsPlatform()
      ..snapshot = _snapshot(
        bubbleEnabled: true,
        overlayPermissionGranted: true,
      );
    await _pumpSettings(tester, platform);

    final toggle = tester.widget<SwitchListTile>(
      find.byKey(const ValueKey('floating-counter-toggle')),
    );
    expect(toggle.value, isTrue);
    expect(find.text('Overlay access on'), findsOneWidget);
    expect(find.textContaining('The counter shows'), findsNothing);
  });

  testWidgets('access status is separate from app-version support', (
    tester,
  ) async {
    final platform = FakeSettingsPlatform()
      ..snapshot = _snapshot(
        serviceEnabled: true,
        serviceOperational: true,
        bubbleEnabled: true,
        overlayPermissionGranted: true,
        profileAvailable: false,
      );
    await _pumpSettings(tester, platform, selectedAppIds: {'instagram'});

    expect(find.text('On'), findsOneWidget);
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.textContaining('supported yet'), findsNothing);
  });

  testWidgets(
    'estimated counting starts with tracking consent and has no toggle',
    (tester) async {
      final platform = FakeSettingsPlatform()
        ..snapshot = _snapshot(
          serviceEnabled: true,
          serviceOperational: true,
          bubbleEnabled: true,
          overlayPermissionGranted: true,
          profileAvailable: false,
          debugProfileAvailable: true,
          debugCountingEnabled: true,
        );
      await _pumpSettings(tester, platform, selectedAppIds: {'instagram'});

      expect(find.byKey(const ValueKey('debug-counting-toggle')), findsNothing);
      expect(find.text('1 selected'), findsOneWidget);
    },
  );

  testWidgets('app selection and appearance changes call their owners', (
    tester,
  ) async {
    final platform = FakeSettingsPlatform();
    Set<String>? selectedApps;
    AppAppearance? appearance;
    await _pumpSettings(
      tester,
      platform,
      selectedAppIds: {'instagram'},
      onSelectedAppIdsChanged: (ids) async => selectedApps = ids,
      onAppearanceChanged: (value) => appearance = value,
    );

    await tester.tap(find.text('Apps'));
    await tester.pumpAndSettle();
    expect(find.text('Select apps to track'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings-app-youtube')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('settings-app-youtube')),
          )
          .value,
      isFalse,
    );
    await tester.tap(find.byKey(const ValueKey('settings-app-youtube')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('settings-app-youtube')),
          )
          .value,
      isTrue,
    );
    expect(selectedApps, isNull);
    expect(platform.selectedApps, {'instagram'});
    await tester.tap(find.byKey(const ValueKey('settings-apps-apply')));
    await tester.pumpAndSettle();
    expect(selectedApps, {'instagram', 'youtube'});

    await tester.ensureVisible(
      find.byKey(const ValueKey('appearance-selector')),
    );
    await tester.tap(find.byKey(const ValueKey('appearance-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AMOLED').last);
    await tester.pumpAndSettle();
    expect(appearance, AppAppearance.amoled);
  });

  testWidgets('app picker shows the installed version read from the device', (
    tester,
  ) async {
    final platform = FakeSettingsPlatform();
    await _pumpSettings(tester, platform);

    await tester.tap(find.text('Apps'));
    await tester.pumpAndSettle();

    expect(find.text('Version 454.0.0.54.77'), findsOneWidget);
    expect(find.text('Available'), findsNothing);
  });

  testWidgets('Accessibility settings require affirmative disclosure consent', (
    tester,
  ) async {
    final platform = FakeSettingsPlatform()
      ..snapshot = _snapshot(consent: false);
    await _pumpSettings(tester, platform);

    await tester.scrollUntilVisible(
      find.text('Review details'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Review details'));
    await tester.pumpAndSettle();
    expect(platform.accessibilitySettingsCalls, 0);
    expect(
      find.text('I understand how this access will be used.'),
      findsOneWidget,
    );

    final acknowledgement = find.text(
      'I understand how this access will be used.',
    );
    await tester.ensureVisible(acknowledgement);
    await tester.pumpAndSettle();
    await tester.tap(acknowledgement);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(platform.consentAcknowledged, isTrue);
    expect(platform.accessibilitySettingsCalls, 1);

    platform.snapshot = _snapshot(
      consent: true,
      serviceEnabled: true,
      serviceOperational: true,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('On'), findsOneWidget);
  });

  testWidgets('overlay denial clears the enabled preference after return', (
    tester,
  ) async {
    final platform = FakeSettingsPlatform();
    await _pumpSettings(tester, platform);
    await tester.ensureVisible(
      find.byKey(const ValueKey('floating-counter-toggle')),
    );
    await tester.tap(find.byKey(const ValueKey('floating-counter-toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(platform.overlaySettingsCalls, 1);
    expect(platform.bubbleEnabled, isTrue);
    platform.snapshot = _snapshot(consent: true, bubbleEnabled: true);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(platform.bubbleEnabled, isFalse);
    final counterToggle = tester.widget<SwitchListTile>(
      find.byKey(const ValueKey('floating-counter-toggle')),
    );
    expect(counterToggle.value, isFalse);
    expect(find.text('Review overlay access'), findsNothing);
  });

  testWidgets('refreshes permissions after an external Settings return', (
    tester,
  ) async {
    final platform = FakeSettingsPlatform()
      ..snapshot = _snapshot(
        consent: true,
        serviceEnabled: true,
        serviceOperational: true,
        bubbleEnabled: true,
        overlayPermissionGranted: true,
      );
    await _pumpSettings(tester, platform);
    expect(find.text('On'), findsOneWidget);
    expect(find.text('Overlay access on'), findsOneWidget);

    platform.snapshot = _snapshot(
      consent: true,
      serviceEnabled: false,
      serviceOperational: false,
      bubbleEnabled: true,
      overlayPermissionGranted: false,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Off'), findsOneWidget);
    expect(find.text('Overlay access needed'), findsOneWidget);
  });

  testWidgets('shows access as on after a recovered same-day service gap', (
    tester,
  ) async {
    final platform = FakeSettingsPlatform()
      ..snapshot = _snapshot(
        consent: true,
        serviceEnabled: true,
        serviceOperational: true,
        serviceInterruptedToday: true,
      );

    await _pumpSettings(tester, platform);

    expect(find.text('On'), findsOneWidget);
    expect(find.text('Check needed'), findsNothing);
  });

  testWidgets('privacy policy opens the published page', (tester) async {
    final opened = <Uri>[];
    await _pumpSettings(
      tester,
      FakeSettingsPlatform(),
      launchPrivacyPolicy: (uri) async {
        opened.add(uri);
        return true;
      },
    );
    final scrollable = find.byType(Scrollable).first;
    for (var attempt = 0; attempt < 4; attempt++) {
      await tester.drag(scrollable, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('Privacy Policy').last);
    await tester.tap(find.text('Privacy Policy').last);
    await tester.pumpAndSettle();

    expect(
      opened.single.toString(),
      'https://sites.google.com/view/rooko/home',
    );
    expect(find.text('Last updated: November 18, 2026'), findsNothing);
  });

  testWidgets('appearance selection persists and applies the AMOLED theme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(432, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(disableAnimations: true),
        child: const RookoApp(
          onboardingComplete: true,
          initialAppearance: AppAppearance.system,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('top-nav-settings')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('appearance-selector')),
    );
    await tester.tap(find.byKey(const ValueKey('appearance-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AMOLED').last);
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('rooko_appearance'), 'amoled');
    expect(
      Theme.of(tester.element(find.byKey(const ValueKey('top-nav-settings'))))
          .colorScheme
          .surface,
      AppColors.canvasAmoled,
    );
  });
}

Future<void> _pumpSettings(
  WidgetTester tester,
  FakeSettingsPlatform platform, {
  Set<String> selectedAppIds = const {},
  Future<void> Function(Set<String>)? onSelectedAppIdsChanged,
  ValueChanged<AppAppearance>? onAppearanceChanged,
  Future<bool> Function(Uri)? launchPrivacyPolicy,
  Size viewSize = const Size(432, 960),
  double textScale = 1,
  ThemeData? theme,
  ProController? pro,
}) async {
  tester.view.physicalSize = viewSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData.fromView(tester.view)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: MaterialApp(
        theme: theme,
        home: Scaffold(
          body: SettingsScreen(
            trackingPlatform: platform,
            selectedAppIds: selectedAppIds,
            onSelectedAppIdsChanged: onSelectedAppIdsChanged ?? (_) async {},
            appearance: AppAppearance.system,
            onAppearanceChanged: onAppearanceChanged ?? (_) {},
            launchPrivacyPolicy: launchPrivacyPolicy,
            pro: pro,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

TrackingSnapshot _snapshot({
  bool consent = true,
  bool serviceEnabled = false,
  bool serviceOperational = false,
  bool serviceInterruptedToday = false,
  bool bubbleEnabled = false,
  bool overlayPermissionGranted = false,
  bool profileAvailable = true,
  bool debugProfileAvailable = false,
  bool debugCountingEnabled = false,
}) => TrackingSnapshot(
  serviceEnabled: serviceEnabled,
  serviceOperational: serviceOperational,
  serviceInterruptedToday: serviceInterruptedToday,
  consentAcknowledged: consent,
  bubbleEnabled: bubbleEnabled,
  debugCountingEnabled: debugCountingEnabled,
  overlayPermissionGranted: overlayPermissionGranted,
  appVersion: '1.0.0',
  checkedAtMillis: 1,
  localDate: '2026-11-10',
  apps: {
    'instagram': AppTrackingSnapshot(
      appId: 'instagram',
      selected: true,
      installed: true,
      versionName: '454.0.0.54.77',
      profileAvailable: profileAvailable,
      debugProfileAvailable: debugProfileAvailable,
      confidence: TrackingConfidence.estimated,
      confirmedCount: 0,
      estimatedCount: 0,
    ),
  },
);

class FakeSettingsPlatform implements TrackingPlatform {
  TrackingSnapshot snapshot = _snapshot();
  Set<String> selectedApps = {};
  bool consentAcknowledged = true;
  bool bubbleEnabled = false;
  int accessibilitySettingsCalls = 0;
  int overlaySettingsCalls = 0;
  bool grantNotifications = true;
  final List<String> paymentPauseCalls = [];

  @override
  Future<void> setSelectedApps(Set<String> appIds) async {
    selectedApps = Set.of(appIds);
  }

  @override
  Future<void> setConsentAcknowledged(bool acknowledged) async {
    consentAcknowledged = acknowledged;
    snapshot = _snapshot(consent: acknowledged);
  }

  @override
  Future<void> setBubbleEnabled(bool enabled) async {
    bubbleEnabled = enabled;
    snapshot = _snapshot(consent: consentAcknowledged, bubbleEnabled: enabled);
  }

  @override
  Future<bool> openOverlaySettings() async {
    overlaySettingsCalls++;
    return true;
  }

  @override
  Future<bool> openAccessibilitySettings() async {
    accessibilitySettingsCalls++;
    return true;
  }

  @override
  Future<bool> pauseForPayment() async {
    paymentPauseCalls.add('pause');
    return true;
  }

  @override
  Future<bool> requestNotificationPermission() async {
    paymentPauseCalls.add('permission');
    return grantNotifications;
  }

  @override
  Future<bool> openPaymentPauseSettings() async => true;

  @override
  Future<bool> openSupportedApp(String appId) async => true;

  @override
  Future<bool> openInstagramProfile(String handle) async => true;

  @override
  Future<bool> openInstagramHashtag(String tag) async => true;

  @override
  Future<bool> openYoutubeDestination(String url) async => true;

  @override
  Future<bool> openYoutubeSearch(String query) async => true;

  @override
  Future<bool> openExternalBrowser(Uri uri) async => true;

  @override
  Future<bool> openSupportedAppSettings(String appId) async => true;

  @override
  Future<bool> openSupportEmail(SupportEmailKind kind) async => true;

  @override
  Future<TrackingSnapshot> getSnapshot(Set<String> appIds) async => snapshot;

  @override
  Future<ProgressRange> queryProgress(
    DateTime startDate,
    DateTime endDate,
  ) async => const ProgressRange(checkedAtMillis: 0, days: []);

  @override
  Future<ProgressCorrection> addCorrection({
    required String localDate,
    required String appId,
    required int delta,
    String? reason,
  }) async => throw UnimplementedError();

  @override
  Future<ProgressCorrection> undoCorrection(String correctionId) async =>
      throw UnimplementedError();
}
