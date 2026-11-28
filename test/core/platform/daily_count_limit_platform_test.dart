import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/core/platform/daily_count_limit_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.heykakaa.rooko/daily_count_limit_v1');

  tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, null));

  test('snapshot retains threshold, local status, and per-app availability', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => <String, Object?>{
              'schemaVersion': 1,
              'enabled': true,
              'limit': 100,
              'disclosureAccepted': true,
              'trackingConsent': true,
              'accessibilityEnabled': true,
              'serviceOperational': true,
              'total': 100,
              'status': 'reached',
              'targets': <String, Object?>{
                'instagram': <String, Object?>{'selected': true, 'available': true},
                'youtube': <String, Object?>{'selected': true, 'available': false},
              },
            });

    final snapshot = await const MethodChannelDailyCountLimitPlatform().getSnapshot();
    expect(snapshot.limit, 100);
    expect(snapshot.status, DailyCountLimitStatus.reached);
    expect(snapshot.targets['instagram']?.available, true);
    expect(snapshot.targets['youtube']?.available, false);
  });
}
