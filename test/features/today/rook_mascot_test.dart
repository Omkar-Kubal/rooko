import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:rooko/features/today/rook_mascot.dart';
import 'package:rooko/features/today/rook_state.dart';

void main() {
  testWidgets('reduced motion uses each state label with its static frame', (
    tester,
  ) async {
    for (final state in RookState.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(body: RookMascot(state: state)),
          ),
        ),
      );
      await tester.pump();

      expect(find.bySemanticsLabel('${state.label} Rook'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('backgrounded Rook uses a static frame without Rive', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RookMascot(state: RookState.strained)),
      ),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the eyes Rive file and every static frame are bundled', (
    tester,
  ) async {
    final riveAsset = await rootBundle.load(RookState.riveAsset);
    expect(riveAsset.lengthInBytes, greaterThan(0));
    for (final state in RookState.values) {
      final svg = await rootBundle.load(state.svgAsset);
      expect(svg.lengthInBytes, greaterThan(0), reason: state.label);
      final png = await rootBundle.load(state.pngAsset);
      expect(png.lengthInBytes, greaterThan(0), reason: state.label);
    }
  });
}
