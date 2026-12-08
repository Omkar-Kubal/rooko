/// Release notes shipped with the current Android app version.
///
/// Keep this list factual and update it with each app release. Older release
/// history is intentionally not reconstructed.
abstract final class LocalReleaseNotes {
  static const version = '1.0.1';
  static const entries = <String>[
    'A new, better-fitting app icon on your home screen.',
  ];

  static List<String> forVersion(String versionName) =>
      versionName == version ? entries : const <String>[];
}
