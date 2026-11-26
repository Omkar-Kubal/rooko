import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/features/settings/creator_shelf_repository.dart';
import 'package:rooko/features/settings/creator_shelf_screen.dart';
import 'package:rooko/features/settings/focus_tools_screen.dart';
import 'package:rooko/features/settings/hashtag_shelf_repository.dart';
import 'package:rooko/features/settings/hashtag_shelf_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('opens Purposeful Launch from Focus tools and shows categories', (
    tester,
  ) async {
    await _pumpToday(tester);
    await _openPurposefulLaunch(tester);

    expect(find.text('Start with purpose'), findsOneWidget);
    expect(find.text('Creator'), findsOneWidget);
    expect(find.text('Hashtag'), findsOneWidget);
    expect(find.text('Long video'), findsOneWidget);
  });

  testWidgets('reuses existing Creator and Hashtag shelf data', (tester) async {
    final creatorRepository = CreatorShelfRepository();
    final hashtagRepository = HashtagShelfRepository();
    await creatorRepository.add('study.creator');
    await hashtagRepository.add('fitness');
    await _pumpToday(tester);
    await _openPurposefulLaunch(tester);

    await tester.tap(find.byKey(const ValueKey('purposeful-launch-creator')));
    await tester.pumpAndSettle();
    expect(find.text('@study.creator'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('purposeful-launch-hashtag')));
    await tester.pumpAndSettle();
    expect(find.text('#fitness'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getStringList(CreatorShelfRepository.storageKey), [
      'study.creator',
    ]);
    expect(preferences.getStringList(HashtagShelfRepository.storageKey), [
      'fitness',
    ]);
    expect(
      preferences.getKeys().where((key) => key.contains('purposeful')),
      isEmpty,
    );
  });

  testWidgets('offers Add and Open normally for an empty creator shelf', (
    tester,
  ) async {
    var openedNormally = 0;
    await _pumpToday(
      tester,
      openInstagramApp: () async {
        openedNormally++;
        return true;
      },
    );
    await _openPurposefulLaunch(tester);
    await tester.tap(find.byKey(const ValueKey('purposeful-launch-creator')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('creator-add-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('creator-open-app')), findsOneWidget);
    expect(find.text('No creators saved yet.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('creator-open-app')));
    await tester.pumpAndSettle();
    expect(openedNormally, 1);
    expect(find.text('Today root'), findsOneWidget);
  });

  testWidgets('returns to Today after a successful profile handoff', (
    tester,
  ) async {
    await CreatorShelfRepository().add('study.creator');
    await _pumpToday(tester, openInstagramProfile: (_) async => true);
    await _openPurposefulLaunch(tester);
    await tester.tap(find.byKey(const ValueKey('purposeful-launch-creator')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('creator-open-study.creator')));
    await tester.pumpAndSettle();

    expect(find.text('Today root'), findsOneWidget);
    expect(find.text('Start with purpose'), findsNothing);
  });

  testWidgets('keeps fallback available after a failed profile handoff', (
    tester,
  ) async {
    await CreatorShelfRepository().add('study.creator');
    await _pumpToday(tester, openInstagramProfile: (_) async => false);
    await _openPurposefulLaunch(tester);
    await tester.tap(find.byKey(const ValueKey('purposeful-launch-creator')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('creator-open-study.creator')));
    await tester.pumpAndSettle();

    expect(find.text('Instagram couldn’t open this profile'), findsOneWidget);
    expect(find.byKey(const ValueKey('creator-open-browser')), findsOneWidget);
    expect(find.text('Today root'), findsNothing);
  });

  testWidgets('routes the creator fallback to the injected browser handoff', (
    tester,
  ) async {
    Uri? browserUri;
    await CreatorShelfRepository().add('study.creator');
    await _pumpToday(
      tester,
      openInstagramProfile: (_) async => false,
      openExternalBrowser: (uri) async {
        browserUri = uri;
        return true;
      },
    );
    await _openPurposefulLaunch(tester);
    await tester.tap(find.byKey(const ValueKey('purposeful-launch-creator')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('creator-open-study.creator')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('creator-open-browser')));
    await tester.pumpAndSettle();

    expect(browserUri?.toString(), 'https://www.instagram.com/study.creator/');
    expect(find.text('Today root'), findsOneWidget);
  });
}

Future<void> _pumpToday(
  WidgetTester tester, {
  InstagramProfileOpener? openInstagramProfile,
  InstagramHashtagOpener? openInstagramHashtag,
  InstagramAppOpener? openInstagramApp,
  Future<bool> Function(Uri uri)? openExternalBrowser,
}) async {
  tester.view.physicalSize = const Size(432, 960);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Today root'),
                TextButton(
                  key: const ValueKey('open-focus-tools'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FocusToolsScreen(
                        openInstagramProfile:
                            openInstagramProfile ?? (_) async => true,
                        openInstagramHashtag:
                            openInstagramHashtag ?? (_) async => true,
                        openInstagramApp: openInstagramApp ?? () async => true,
                        openYoutubeDestination: (_) async => true,
                        openYoutubeSearch: (_) async => true,
                        openYoutubeApp: () async => true,
                        openExternalBrowser:
                            openExternalBrowser ?? (_) async => false,
                        onSuccessfulLaunch: () =>
                            Navigator.of(context)
                                .popUntil((route) => route.isFirst),
                      ),
                    ),
                  ),
                  child: const Text('Focus tools'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openPurposefulLaunch(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('open-focus-tools')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('focus-tools-purposeful-launch')));
  await tester.pumpAndSettle();
}
