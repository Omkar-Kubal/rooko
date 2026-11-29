import 'package:flutter_test/flutter_test.dart';
import 'package:rooko/core/models/youtube_destination.dart';

void main() {
  group('YoutubeDestination.parse', () {
    test('canonicalizes supported video, playlist, and channel URLs', () {
      final video = YoutubeDestination.parse(
        'https://m.youtube.com/watch?v=Abcdef_1234&si=tracking',
      );
      final playlist = YoutubeDestination.parse(
        'https://www.youtube.com/playlist?list=PL_abcdef-123&feature=share',
      );
      final handle = YoutubeDestination.parse(
        'https://youtube.com/@my.channel',
      );
      final legacyChannel = YoutubeDestination.parse(
        'https://m.youtube.com/channel/UCabc_123',
      );

      expect(video.url, 'https://www.youtube.com/watch?v=Abcdef_1234');
      expect(video.kind, YoutubeDestinationKind.video);
      expect(
        playlist.url,
        'https://www.youtube.com/playlist?list=PL_abcdef-123',
      );
      expect(playlist.kind, YoutubeDestinationKind.playlist);
      expect(handle.url, 'https://www.youtube.com/@my.channel');
      expect(handle.kind, YoutubeDestinationKind.channel);
      expect(legacyChannel.url, 'https://www.youtube.com/channel/UCabc_123');
    });

    test('accepts youtu.be video links and rejects Shorts routes', () {
      expect(
        YoutubeDestination.parse('https://youtu.be/Abcdef_1234?si=share').url,
        'https://www.youtube.com/watch?v=Abcdef_1234',
      );
      expect(
        () =>
            YoutubeDestination.parse('https://youtube.com/shorts/Abcdef_1234'),
        throwsFormatException,
      );
    });

    test('accepts Unicode channel handles in raw and encoded paths', () {
      final handle = '@हिंदी_किताबें';
      final raw = YoutubeDestination.parse('https://youtube.com/$handle');
      final encoded = YoutubeDestination.parse(
        'https://youtube.com/${Uri.encodeComponent(handle)}',
      );

      expect(raw.url, 'https://www.youtube.com/$handle');
      expect(encoded.url, raw.url);
      for (final suffix in ['%2Fother', '%5Cother', '%00']) {
        expect(
          () => YoutubeDestination.parse('https://youtube.com/@handle$suffix'),
          throwsFormatException,
        );
      }
    });

    test('accepts common shared link shapes', () {
      const video = 'https://www.youtube.com/watch?v=Abcdef_1234';
      for (final value in [
        'http://youtube.com/watch?v=Abcdef_1234',
        'http://youtu.be/Abcdef_1234',
        'https://youtube.com/watch?v=Abcdef_1234#t=30',
        'https://youtu.be/Abcdef_1234?t=30#details',
        'https://www.youtube.com/live/Abcdef_1234?si=share',
        'https://www.youtube.com/embed/Abcdef_1234',
      ]) {
        final parsed = YoutubeDestination.parse(value);
        expect(parsed.url, video, reason: value);
        expect(parsed.kind, YoutubeDestinationKind.video, reason: value);
      }
      expect(
        YoutubeDestination.parse(
          'https://m.youtube.com/watch?v=Abcdef_1234&list=PL_abc-123&index=2',
        ).url,
        'https://www.youtube.com/watch?v=Abcdef_1234&list=PL_abc-123',
      );
    });

    test('explains that YouTube Music links are unsupported', () {
      expect(
        () => YoutubeDestination.parse(
          'https://music.youtube.com/watch?v=Abcdef_1234',
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('YouTube Music'),
          ),
        ),
      );
    });

    test('rejects malformed and deceptive destination URLs', () {
      for (final value in [
        'ftp://youtube.com/watch?v=Abcdef_1234',
        'http://youtube.com:8080/watch?v=Abcdef_1234',
        'https://youtube.com/live/short',
        'https://youtube.com/embed/Abcdef_1234/extra',
        'https://youtube.com/watch?v=Abcdef_1234&list=',
        'https://youtube.com/watch?v=Abcdef_1234&list=a&list=b',
        'https://youtube.com.evil.test/watch?v=Abcdef_1234',
        'https://youtube.com@evil.test/watch?v=Abcdef_1234',
        'https://user:pass@youtube.com/watch?v=Abcdef_1234',
        'https://youtube.com:8443/watch?v=Abcdef_1234',
        'https://youtube.com/watch?v=short',
        'https://youtube.com/watch?v=Abcdef_1234&v=OtherID_1234',
        'https://youtube.com/playlist?list=',
        'https://youtube.com/unexpected/route',
        'not a url',
      ]) {
        expect(
          () => YoutubeDestination.parse(value),
          throwsFormatException,
          reason: value,
        );
      }
    });

    test('trims labels and derives a concise label when omitted', () {
      final labeled = YoutubeDestination.parse(
        'https://youtu.be/Abcdef_1234',
        label: '  My video  ',
      );
      final generated = YoutubeDestination.parse(
        'https://youtu.be/Abcdef_1234',
      );
      final longPlaylist = YoutubeDestination.parse(
        'https://youtube.com/playlist?list=${'x' * 128}',
      );

      expect(labeled.label, 'My video');
      expect(generated.label, contains('Abcdef_1234'));
      expect(longPlaylist.label.runes.length, 60);
      expect(
        () => YoutubeDestination.parse(
          'https://youtu.be/Abcdef_1234',
          label: 'x' * 61,
        ),
        throwsFormatException,
      );
      expect(
        YoutubeDestination.parse(
          'https://youtu.be/Abcdef_1234',
          label: '😀' * 60,
        ).label.runes.length,
        60,
      );
    });
  });

  test('builds a percent-encoded HTTPS search URI', () {
    final uri = YoutubeDestination.searchUriFor('  हिंदी & fitness  ');

    expect(uri.scheme, 'https');
    expect(uri.host, 'www.youtube.com');
    expect(uri.path, '/results');
    expect(uri.queryParameters, {'search_query': 'हिंदी & fitness'});
    expect(uri.toString(), contains('%26'));
    expect(() => YoutubeDestination.searchUriFor('   '), throwsFormatException);
    expect(
      () => YoutubeDestination.searchUriFor('x' * 201),
      throwsFormatException,
    );
    expect(
      () => YoutubeDestination.searchUriFor('one\ntwo'),
      throwsFormatException,
    );
    for (final invalid in [
      '${' ' * 201}x',
      'query\t',
      '\nquery',
      'query\u0085',
    ]) {
      expect(
        () => YoutubeDestination.searchUriFor(invalid),
        throwsFormatException,
        reason: invalid,
      );
    }
  });
}
