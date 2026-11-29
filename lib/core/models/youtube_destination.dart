/// A locally saved YouTube video, playlist, or channel destination.
enum YoutubeDestinationKind { video, playlist, channel }

class YoutubeDestination {
  const YoutubeDestination._({
    required this.url,
    required this.label,
    required this.kind,
  });

  final String url;
  final String label;
  final YoutubeDestinationKind kind;

  static YoutubeDestination parse(String input, {String? label}) {
    final uri = Uri.tryParse(input.trim());
    // http links are upgraded to https on the same exact hosts; fragments such
    // as `#t=30` are dropped rather than rejected.
    final scheme = uri?.scheme.toLowerCase();
    final defaultPort = switch (scheme) {
      'https' => 443,
      'http' => 80,
      _ => null,
    };
    if (uri != null &&
        uri.hasAuthority &&
        defaultPort != null &&
        uri.host.toLowerCase() == 'music.youtube.com') {
      throw const FormatException('YouTube Music links are not supported.');
    }
    if (uri == null ||
        !uri.hasAuthority ||
        defaultPort == null ||
        uri.userInfo.isNotEmpty ||
        uri.port != defaultPort ||
        !_hosts.contains(uri.host.toLowerCase())) {
      throw const FormatException(
        'Enter a valid YouTube video, playlist, or channel link.',
      );
    }

    final segments = List<String>.of(uri.pathSegments);
    if (segments.isNotEmpty && segments.last.isEmpty) segments.removeLast();
    if (segments.any((segment) => segment.isEmpty)) {
      throw const FormatException('Enter a valid YouTube destination link.');
    }

    late final YoutubeDestinationKind kind;
    late final String canonicalUrl;
    late final String defaultLabel;

    if (uri.host.toLowerCase() == 'youtu.be') {
      if (segments.length != 1 || !_videoId.hasMatch(segments.single)) {
        throw const FormatException('Enter a valid YouTube video link.');
      }
      final id = segments.single;
      kind = YoutubeDestinationKind.video;
      canonicalUrl = 'https://www.youtube.com/watch?v=$id';
      defaultLabel = 'Video · $id';
    } else if (segments.length == 1 && segments.single == 'watch') {
      final ids = uri.queryParametersAll['v'];
      if (ids == null || ids.length != 1 || !_videoId.hasMatch(ids.single)) {
        throw const FormatException('Enter a valid YouTube video link.');
      }
      final id = ids.single;
      final lists = uri.queryParametersAll['list'];
      if (lists != null &&
          (lists.length != 1 || !_playlistId.hasMatch(lists.single))) {
        throw const FormatException('Enter a valid YouTube playlist link.');
      }
      kind = YoutubeDestinationKind.video;
      canonicalUrl = lists == null
          ? 'https://www.youtube.com/watch?v=$id'
          : 'https://www.youtube.com/watch?v=$id&list=${lists.single}';
      defaultLabel = 'Video · $id';
    } else if (segments.length == 2 &&
        const {'live', 'embed'}.contains(segments.first)) {
      final id = segments.last;
      if (!_videoId.hasMatch(id)) {
        throw const FormatException('Enter a valid YouTube video link.');
      }
      kind = YoutubeDestinationKind.video;
      canonicalUrl = 'https://www.youtube.com/watch?v=$id';
      defaultLabel = 'Video · $id';
    } else if (segments.length == 1 && segments.single == 'playlist') {
      final ids = uri.queryParametersAll['list'];
      if (ids == null || ids.length != 1 || !_playlistId.hasMatch(ids.single)) {
        throw const FormatException('Enter a valid YouTube playlist link.');
      }
      final id = ids.single;
      kind = YoutubeDestinationKind.playlist;
      canonicalUrl = 'https://www.youtube.com/playlist?list=$id';
      defaultLabel = 'Playlist · $id';
    } else if (segments.length == 1 && segments.single.startsWith('@')) {
      final handle = segments.single.substring(1);
      if (!_channelPart.hasMatch(handle)) {
        throw const FormatException('Enter a valid YouTube channel link.');
      }
      kind = YoutubeDestinationKind.channel;
      canonicalUrl = 'https://www.youtube.com/@$handle';
      defaultLabel = 'Channel · @$handle';
    } else if (segments.length == 2 &&
        const {'channel', 'c', 'user'}.contains(segments.first) &&
        _channelPart.hasMatch(segments.last)) {
      kind = YoutubeDestinationKind.channel;
      canonicalUrl = 'https://www.youtube.com/${segments.join('/')}';
      defaultLabel = 'Channel · ${segments.last}';
    } else {
      throw const FormatException(
        'Enter a supported YouTube video, playlist, or channel link.',
      );
    }

    final normalizedLabel = label?.trim();
    if (normalizedLabel != null && normalizedLabel.runes.length > 60) {
      throw const FormatException('Names can be up to 60 characters.');
    }

    return YoutubeDestination._(
      url: canonicalUrl,
      label: normalizedLabel == null || normalizedLabel.isEmpty
          ? _boundedLabel(defaultLabel)
          : normalizedLabel,
      kind: kind,
    );
  }

  static Uri searchUriFor(String query) {
    if (query.runes.length > 200 ||
        query.runes.any(
          (rune) => rune < 0x20 || (rune >= 0x7f && rune <= 0x9f),
        )) {
      throw const FormatException('Enter a search up to 200 characters.');
    }
    final normalized = query.trim();
    if (normalized.isEmpty) {
      throw const FormatException('Enter a search up to 200 characters.');
    }
    return Uri.https('www.youtube.com', '/results', {
      'search_query': normalized,
    });
  }

  static const _hosts = {
    'youtube.com',
    'www.youtube.com',
    'm.youtube.com',
    'youtu.be',
  };
  static final _videoId = RegExp(r'^[A-Za-z0-9_-]{11}$');
  static final _playlistId = RegExp(r'^[A-Za-z0-9_-]{1,128}$');
  static final _channelPart = RegExp(
    r'^[\p{L}\p{M}\p{N}._-]{1,100}$',
    unicode: true,
  );

  static String _boundedLabel(String label) =>
      String.fromCharCodes(label.runes.take(60));
}
