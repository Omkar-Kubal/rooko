import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/core/pro/pro_controller.dart';

import 'support/fake_pro_billing.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
    disableAnimations: true,
  );
  // Existing Focus tools tests run with Pro unlocked; Pro tests inject their own.
  ProController.shared = testProController(testUnlock: true);
  await testMain();
}
