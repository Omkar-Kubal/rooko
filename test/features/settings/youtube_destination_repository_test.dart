import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/features/settings/youtube_destination_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('preserves insertion order when loading saved destinations', () async {
    final repository = YoutubeDestinationRepository();
    await repository.add('https://youtu.be/Abcdef_1234', label: 'First');
    await repository.add('https://youtu.be/Zyxwvu_9876', label: 'Second');

    final loaded = await YoutubeDestinationRepository().load();

    expect(loaded.map((item) => item.label), ['First', 'Second']);
  });

  test('rejects duplicate canonical URLs on add and replace', () async {
    final repository = YoutubeDestinationRepository();
    await repository.add('https://youtu.be/Abcdef_1234');

    expect(
      await repository.add('https://youtube.com/watch?v=Abcdef_1234'),
      isFalse,
    );
    await repository.add('https://youtu.be/Zyxwvu_9876');
    expect(
      await repository.replace(
        'https://youtu.be/Zyxwvu_9876',
        'https://youtube.com/watch?v=Abcdef_1234',
      ),
      isFalse,
    );
  });

  test(
    'persists and reloads a playlist with a generated bounded label',
    () async {
      final repository = YoutubeDestinationRepository();
      final id = 'x' * 128;

      expect(
        await repository.add('https://youtube.com/playlist?list=$id'),
        isTrue,
      );

      final reloaded = await YoutubeDestinationRepository().load();
      expect(reloaded, hasLength(1));
      expect(reloaded.single.label.runes.length, 60);
    },
  );

  test('edits and removes saved destinations', () async {
    final repository = YoutubeDestinationRepository();
    await repository.add('https://youtu.be/Abcdef_1234', label: 'Old');

    expect(
      await repository.replace(
        'https://youtube.com/watch?v=Abcdef_1234',
        'https://youtu.be/Abcdef_1234',
        label: 'Updated',
      ),
      isTrue,
    );
    expect((await repository.load()).single.label, 'Updated');
    expect(await repository.remove('https://youtu.be/Abcdef_1234'), isTrue);
    expect(await repository.load(), isEmpty);
  });

  test('ignores invalid and duplicate stored rows on load', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(YoutubeDestinationRepository.storageKey, [
      '{"url":"https://youtu.be/Abcdef_1234","label":"First"}',
      '{"url":"https://youtube.com/watch?v=Abcdef_1234","label":"Duplicate"}',
      '{"url":"https://youtube.com/shorts/Abcdef_1234","label":"Invalid"}',
      'not-json',
      '{"url":"https://youtu.be/Zyxwvu_9876","label":"Second"}',
    ]);

    final loaded = await YoutubeDestinationRepository().load();

    expect(loaded.map((item) => item.label), ['First', 'Second']);
    expect(loaded.map((item) => item.url), [
      'https://www.youtube.com/watch?v=Abcdef_1234',
      'https://www.youtube.com/watch?v=Zyxwvu_9876',
    ]);
  });
}
