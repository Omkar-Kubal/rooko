import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/models/youtube_destination.dart';

/// Persists user-selected YouTube destinations in private local preferences.
class YoutubeDestinationRepository {
  YoutubeDestinationRepository({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const storageKey = 'rooko_youtube_destinations';

  final Future<SharedPreferences> Function() _preferencesProvider;

  Future<List<YoutubeDestination>> load() async {
    final preferences = await _preferencesProvider();
    final stored = preferences.getStringList(storageKey) ?? const <String>[];
    final destinations = <YoutubeDestination>[];
    final seen = <String>{};
    final normalizedStorage = <String>[];
    for (final value in stored) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is! Map<String, dynamic> || decoded['url'] is! String) {
          continue;
        }
        final destination = YoutubeDestination.parse(
          decoded['url'] as String,
          label: decoded['label'] is String ? decoded['label'] as String : null,
        );
        if (!seen.add(destination.url)) continue;
        destinations.add(destination);
        normalizedStorage.add(_encode(destination));
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    if (!_sameValues(stored, normalizedStorage)) {
      await preferences.setStringList(storageKey, normalizedStorage);
    }
    return destinations;
  }

  Future<void> save(List<YoutubeDestination> destinations) async {
    final seen = <String>{};
    final values = <String>[];
    for (final value in destinations) {
      final normalized = YoutubeDestination.parse(
        value.url,
        label: value.label,
      );
      if (!seen.add(normalized.url)) {
        throw const FormatException(
          'That YouTube destination is already saved.',
        );
      }
      values.add(_encode(normalized));
    }
    final preferences = await _preferencesProvider();
    final saved = await preferences.setStringList(storageKey, values);
    if (!saved) throw StateError('YouTube destinations could not be saved.');
  }

  Future<bool> add(String url, {String? label}) async {
    final destination = YoutubeDestination.parse(url, label: label);
    final destinations = await load();
    if (destinations.any((item) => item.url == destination.url)) return false;
    destinations.add(destination);
    await save(destinations);
    return true;
  }

  Future<bool> replace(
    String existingUrl,
    String newUrl, {
    String? label,
  }) async {
    final existing = YoutubeDestination.parse(existingUrl);
    final replacement = YoutubeDestination.parse(newUrl, label: label);
    final destinations = await load();
    final index = destinations.indexWhere((item) => item.url == existing.url);
    if (index < 0) return false;
    if (replacement.url != existing.url &&
        destinations.any((item) => item.url == replacement.url)) {
      return false;
    }
    destinations[index] = replacement;
    await save(destinations);
    return true;
  }

  Future<bool> remove(String url) async {
    final destination = YoutubeDestination.parse(url);
    final destinations = await load();
    final originalLength = destinations.length;
    destinations.removeWhere((item) => item.url == destination.url);
    if (destinations.length == originalLength) return false;
    await save(destinations);
    return true;
  }

  String _encode(YoutubeDestination destination) =>
      jsonEncode({'url': destination.url, 'label': destination.label});

  bool _sameValues(List<String> left, List<String> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }
}
