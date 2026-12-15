/// Release notes shipped with the current Android app version.
///
/// Keep this list factual and update it with each app release. Older release
/// history is intentionally not reconstructed.
abstract final class LocalReleaseNotes {
  static const version = '2.0.0';
  static const entries = <String>[
    'Pause Rooko for payment and banking apps from Quick Settings.',
    'New logo, and a new look for Rook.',
  ];

  static List<String> forVersion(String versionName) =>
      versionName == version ? entries : const <String>[];
}
