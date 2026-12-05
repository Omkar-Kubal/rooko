/// Release notes shipped with the current Android app version.
///
/// Keep this list factual and update it with each app release. Older release
/// history is intentionally not reconstructed.
abstract final class LocalReleaseNotes {
  static const version = '1.0.0';
  static const entries = <String>[
    'First release of Rooko.',
    'One daily count of Instagram Reels and YouTube Shorts, with Rook beside it.',
    'Progress shows Day and Week views with hourly detail.',
    'Optional floating counter over recognized feeds.',
    'Rooko Pro adds Daily count limit, Sleep routine, and Creator, Hashtag, and YouTube shelves.',
    'Help & Feedback checks your setup and opens a support email.',
  ];

  static List<String> forVersion(String versionName) =>
      versionName == version ? entries : const <String>[];
}
