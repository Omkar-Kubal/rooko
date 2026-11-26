import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/features/settings/youtube_destination_repository.dart';
import 'package:rooko/features/settings/youtube_destination_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows empty destination actions and normal YouTube launch', (
    tester,
  ) async {
    var openedNormally = 0;
    var successfulLaunches = 0;
    await _pumpScreen(
      tester,
      openYoutubeApp: () async {
        openedNormally++;
        return true;
      },
      onSuccessfulLaunch: () => successfulLaunches++,
    );

    expect(find.text('No destinations saved yet.'), findsOneWidget);
    expect(find.text('Add destination'), findsOneWidget);
    expect(find.text('Search YouTube'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('youtube-open-app')));
    await tester.pumpAndSettle();

    expect(openedNormally, 1);
    expect(successfulLaunches, 1);
  });

  testWidgets(
    'lists saved destinations in order and supports edit and remove',
    (tester) async {
      final repository = YoutubeDestinationRepository();
      await repository.add('https://youtu.be/Abcdef_1234', label: 'First');
      await repository.add('https://youtu.be/Zyxwvu_9876', label: 'Second');
      await _pumpScreen(tester, repository: repository);

      final first = find.text('First');
      final second = find.text('Second');
      expect(
        tester.getTopLeft(first).dy,
        lessThan(tester.getTopLeft(second).dy),
      );

      await tester.tap(
        find.byKey(const ValueKey('youtube-destination-options-0')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('youtube-destination-edit')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('youtube-destination-label-field')),
        'Updated first',
      );
      await tester.tap(find.byKey(const ValueKey('youtube-destination-save')));
      await tester.pumpAndSettle();
      expect(find.text('Updated first'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Updated first')).dy,
        lessThan(tester.getTopLeft(second).dy),
      );

      await tester.tap(
        find.byKey(const ValueKey('youtube-destination-options-0')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('youtube-destination-remove')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('youtube-delete-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Updated first'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
    },
  );

  testWidgets('rejects duplicate destinations in the editor', (tester) async {
    final repository = YoutubeDestinationRepository();
    await repository.add('https://youtu.be/Abcdef_1234', label: 'Saved');
    await _pumpScreen(tester, repository: repository);

    await tester.tap(find.byKey(const ValueKey('youtube-add-destination')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('youtube-destination-url-field')),
      'https://www.youtube.com/watch?v=Abcdef_1234',
    );
    await tester.tap(find.byKey(const ValueKey('youtube-destination-save')));
    await tester.pumpAndSettle();

    expect(
      find.text('That YouTube destination is already saved.'),
      findsOneWidget,
    );
  });

  testWidgets('does not store a one-time search query', (tester) async {
    var receivedQuery = '';
    var successfulLaunches = 0;
    await _pumpScreen(
      tester,
      openYoutubeSearch: (query) async {
        receivedQuery = query;
        return true;
      },
      onSuccessfulLaunch: () => successfulLaunches++,
    );
    await tester.enterText(
      find.byKey(const ValueKey('youtube-search-field')),
      '  हिंदी & fitness  ',
    );
    await tester.tap(find.byKey(const ValueKey('youtube-search-button')));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(receivedQuery, 'हिंदी & fitness');
    expect(
      preferences.getStringList(YoutubeDestinationRepository.storageKey),
      isNull,
    );
    expect(successfulLaunches, 1);
  });

  testWidgets('rejects an overlong search without handing it off', (
    tester,
  ) async {
    var appAttempts = 0;
    var browserAttempts = 0;
    await _pumpScreen(
      tester,
      openYoutubeSearch: (_) async {
        appAttempts++;
        return true;
      },
      openInBrowser: (_) async {
        browserAttempts++;
        return true;
      },
    );

    await tester.enterText(
      find.byKey(const ValueKey('youtube-search-field')),
      'x' * 201,
    );
    await tester.tap(find.byKey(const ValueKey('youtube-search-button')));
    await tester.pumpAndSettle();

    expect(appAttempts, 0);
    expect(browserAttempts, 0);
    expect(find.text('Enter a search up to 200 characters.'), findsOneWidget);
  });

  testWidgets('offers browser fallback after destination handoff failure', (
    tester,
  ) async {
    final repository = YoutubeDestinationRepository();
    await repository.add('https://youtu.be/Abcdef_1234', label: 'Saved video');
    Uri? openedInBrowser;
    var successfulLaunches = 0;
    await _pumpScreen(
      tester,
      repository: repository,
      openYoutubeDestination: (_) async => false,
      openInBrowser: (uri) async {
        openedInBrowser = uri;
        return true;
      },
      onSuccessfulLaunch: () => successfulLaunches++,
    );

    final destinationButton = find.byKey(
      const ValueKey('youtube-destination-open-0'),
    );
    await tester.scrollUntilVisible(
      destinationButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(destinationButton);
    await tester.pumpAndSettle();
    expect(find.text('YouTube couldn’t open this destination'), findsOneWidget);
    expect(
      find.text('https://www.youtube.com/watch?v=Abcdef_1234'),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('youtube-destination-open-browser')),
    );
    await tester.pumpAndSettle();

    expect(
      openedInBrowser?.toString(),
      'https://www.youtube.com/watch?v=Abcdef_1234',
    );
    expect(successfulLaunches, 1);
  });

  testWidgets('offers search retry and browser fallback after search failure', (
    tester,
  ) async {
    var searchCalls = 0;
    var successfulLaunches = 0;
    await _pumpScreen(
      tester,
      openYoutubeSearch: (_) async {
        searchCalls++;
        return false;
      },
      openInBrowser: (_) async => false,
      openYoutubeApp: () async => true,
      onSuccessfulLaunch: () => successfulLaunches++,
    );
    await tester.enterText(
      find.byKey(const ValueKey('youtube-search-field')),
      '  focus music  ',
    );
    await tester.tap(find.byKey(const ValueKey('youtube-search-button')));
    await tester.pumpAndSettle();
    expect(find.text('YouTube couldn’t open this search.'), findsOneWidget);
    expect(find.byKey(const ValueKey('youtube-search-retry')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('youtube-search-open-browser')));
    await tester.pumpAndSettle();
    expect(find.text('No browser could open this search.'), findsOneWidget);
    expect(searchCalls, 1);
    expect(successfulLaunches, 0);

    await tester.tap(find.byKey(const ValueKey('youtube-search-retry')));
    await tester.pumpAndSettle();
    expect(searchCalls, 2);
    await tester.tap(find.byKey(const ValueKey('youtube-open-app')));
    await tester.pumpAndSettle();
    expect(successfulLaunches, 1);
  });

  testWidgets('long destination fallback stays reachable at 200% text', (
    tester,
  ) async {
    final id = 'x' * 128;
    final repository = YoutubeDestinationRepository();
    await repository.add(
      'https://www.youtube.com/playlist?list=$id',
      label: 'Long playlist',
    );
    var browserAttempts = 0;
    await _pumpScreen(
      tester,
      viewportSize: const Size(360, 680),
      textScaler: const TextScaler.linear(2),
      repository: repository,
      openYoutubeDestination: (_) async => false,
      openInBrowser: (_) async {
        browserAttempts++;
        return false;
      },
    );

    final destinationButton = find.byKey(
      const ValueKey('youtube-destination-open-0'),
    );
    await tester.scrollUntilVisible(
      destinationButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(destinationButton);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final browserButton = find.byKey(
      const ValueKey('youtube-destination-open-browser'),
    );
    await tester.scrollUntilVisible(
      browserButton,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(browserButton);
    await tester.pumpAndSettle();

    expect(browserAttempts, 1);
    expect(find.text('No browser could open this link.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('calls successful-launch callback only after accepted handoff', (
    tester,
  ) async {
    final repository = YoutubeDestinationRepository();
    await repository.add('https://youtu.be/Abcdef_1234', label: 'Saved video');
    var successfulLaunches = 0;
    await _pumpScreen(
      tester,
      repository: repository,
      openYoutubeDestination: (_) async => true,
      onSuccessfulLaunch: () => successfulLaunches++,
    );

    await tester.tap(find.byKey(const ValueKey('youtube-destination-open-0')));
    await tester.pumpAndSettle();

    expect(successfulLaunches, 1);
    expect(find.text('YouTube couldn’t open this destination'), findsNothing);
  });
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  YoutubeDestinationRepository? repository,
  Future<bool> Function(String url)? openYoutubeDestination,
  Future<bool> Function(String query)? openYoutubeSearch,
  Future<bool> Function()? openYoutubeApp,
  Future<bool> Function(Uri uri)? openInBrowser,
  VoidCallback? onSuccessfulLaunch,
  Size viewportSize = const Size(432, 960),
  TextScaler? textScaler,
}) async {
  tester.view.physicalSize = viewportSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: textScaler ?? MediaQuery.textScalerOf(context),
          ),
          child: YoutubeDestinationScreen(
            repository: repository,
            openYoutubeDestination: openYoutubeDestination ?? (_) async => true,
            openYoutubeSearch: openYoutubeSearch ?? (_) async => true,
            openYoutubeApp: openYoutubeApp ?? () async => true,
            openInBrowser: openInBrowser ?? (_) async => true,
            onSuccessfulLaunch: onSuccessfulLaunch,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
