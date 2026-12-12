import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/core/platform/sleep_routine_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.heykakaa.rooko/sleep_routine_v1');
  late MethodChannelSleepRoutinePlatform platform;

  setUp(() {
    platform = MethodChannelSleepRoutinePlatform(channel: channel);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'parses routine schedule and operational status from the typed bridge',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            expect(call.method, 'getSnapshot');
            return <String, Object?>{
              'schedule': <String, Object?>{
                'enabled': true,
                'targetAppIds': <String>['instagram'],
                'weekdays': <int>[1, 5],
                'startMinuteOfDay': 1320,
                'endMinuteOfDay': 360,
              },
              'disclosureAccepted': true,
              'accessibilityEnabled': true,
              'serviceOperational': false,
              'targets': <String, Map<String, Object?>>{
                'instagram': <String, Object?>{
                  'installed': true,
                  'profileSupported': true,
                },
                'youtube': <String, Object?>{
                  'installed': false,
                  'profileSupported': false,
                },
              },
              'status': 'service_unavailable',
            };
          });

      final snapshot = await platform.getSnapshot();

      expect(snapshot.schedule.enabled, isTrue);
      expect(snapshot.schedule.targetAppIds, {'instagram'});
      expect(snapshot.schedule.weekdays, {1, 5});
      expect(snapshot.schedule.startMinuteOfDay, 1320);
      expect(snapshot.schedule.endMinuteOfDay, 360);
      expect(snapshot.disclosureAccepted, isTrue);
      expect(snapshot.accessibilityEnabled, isTrue);
      expect(snapshot.serviceOperational, isFalse);
      expect(snapshot.status, SleepRoutineStatus.serviceUnavailable);
      expect(snapshot.targets['instagram']?.installed, isTrue);
      expect(snapshot.targets['youtube']?.installed, isFalse);
    },
  );

  test('saves schedule with stable supported app and weekday order', () async {
    MethodCall? received;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          received = call;
          return null;
        });

    await platform.saveSchedule(
      const SleepRoutineSchedule(
        enabled: false,
        targetAppIds: {'youtube', 'instagram'},
        weekdays: {5, 1},
        startMinuteOfDay: 1320,
        endMinuteOfDay: 360,
      ),
    );

    expect(received?.method, 'saveSchedule');
    final arguments = received?.arguments as Map<Object?, Object?>;
    final schedule = arguments['schedule'] as Map<Object?, Object?>;
    expect(schedule['targetAppIds'], ['instagram', 'youtube']);
    expect(schedule['weekdays'], [1, 5]);
    expect(schedule['startMinuteOfDay'], 1320);
    expect(schedule['endMinuteOfDay'], 360);
  });

  test(
    'purpose consent and enable state use separate bridge methods',
    () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return null;
          });

      await platform.setDisclosureConsent(true);
      await platform.setEnabled(false);

      expect(calls.map((call) => call.method), [
        'setDisclosureConsent',
        'setEnabled',
      ]);
      expect(calls[0].arguments, {'accepted': true});
      expect(calls[1].arguments, {'enabled': false});
    },
  );

  test(
    'occurrence cancellation and Accessibility settings use the bridge',
    () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'cancelCurrentOccurrence' => '2026-11-23',
              'openAccessibilitySettings' => true,
              _ => null,
            };
          });

      final cancelled = await platform.cancelCurrentOccurrence();
      final opened = await platform.openAccessibilitySettings();

      expect(cancelled, DateTime(2026, 11, 23));
      expect(opened, isTrue);
      expect(calls.map((call) => call.method), [
        'cancelCurrentOccurrence',
        'openAccessibilitySettings',
      ]);
    },
  );
}
