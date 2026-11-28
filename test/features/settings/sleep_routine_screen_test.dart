import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/core/design_system/app_colors.dart';
import 'package:rooko/core/design_system/app_theme.dart';
import 'package:rooko/features/settings/sleep_routine_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.heykakaa.rooko/sleep_routine_v1');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('time controls use readable text on dark surfaces', (
    tester,
  ) async {
    _mockDisabledSnapshot(channel);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const SleepRoutineScreen()),
    );
    await tester.pumpAndSettle();

    final timeButtons = tester.widgetList<TextButton>(find.byType(TextButton));
    expect(timeButtons, hasLength(2));
    for (final button in timeButtons) {
      expect(
        button.style?.foregroundColor?.resolve(const <WidgetState>{}),
        AppColors.textOnDark,
      );
    }
  });

  testWidgets('start time can be changed in the in-app time picker', (
    tester,
  ) async {
    _mockDisabledSnapshot(channel);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
        home: const SleepRoutineScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to text input mode'));
    await tester.pumpAndSettle();

    final timeFields = find.byType(TextField);
    expect(timeFields, findsNWidgets(2));
    await tester.enterText(timeFields.first, '21');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('21:00'), findsOneWidget);
  });

  testWidgets('editor remains scrollable at 200 percent text scale', (
    tester,
  ) async {
    _mockDisabledSnapshot(channel);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
          ),
          child: child!,
        ),
        home: const SleepRoutineScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Enable schedule'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Enable schedule'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save changes'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save changes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selected target with estimated recognition shows a note', (
    tester,
  ) async {
    _mockDisabledSnapshot(
      channel,
      targetAppIds: const <String>['instagram'],
      targets: const <String, Object?>{
        'instagram': <String, Object?>{
          'installed': true,
          'profileSupported': true,
          'profileEstimated': true,
        },
      },
    );

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const SleepRoutineScreen()),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Feed recognition is estimated for this version.'),
      findsOneWidget,
    );
  });

  testWidgets('a canceled night is named in the status line', (tester) async {
    _mockDisabledSnapshot(
      channel,
      targetAppIds: const <String>['instagram'],
      enabled: true,
      status: 'cancelledTonight',
    );

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const SleepRoutineScreen()),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Tonight’s pause is canceled. Your weekly schedule stays on.'),
      findsOneWidget,
    );
  });
}

void _mockDisabledSnapshot(
  MethodChannel channel, {
  List<String> targetAppIds = const <String>[],
  Map<String, Object?> targets = const <String, Object?>{},
  bool enabled = false,
  String status = 'disabled',
}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getSnapshot');
        return <String, Object?>{
          'schedule': <String, Object?>{
            'enabled': enabled,
            'targetAppIds': targetAppIds,
            'weekdays': <int>[],
            'startMinuteOfDay': 1320,
            'endMinuteOfDay': 360,
          },
          'disclosureAccepted': enabled,
          'accessibilityEnabled': false,
          'serviceOperational': false,
          'targets': targets,
          'status': status,
        };
      });
}
