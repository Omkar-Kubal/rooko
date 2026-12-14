enum RookState {
  ready,
  strained,
  injured,
  queasy,
  vomiting,
  recovering,
  victorious,
  sleeping;

  static RookState fromCount(int count) {
    if (count < 0) throw ArgumentError.value(count, 'count');
    return switch (count) {
      < 50 => ready,
      < 100 => strained,
      < 150 => injured,
      < 200 => queasy,
      _ => vomiting,
    };
  }

  static RookState forToday({
    required int count,
    required bool monitoringAvailable,
    bool recovering = false,
  }) {
    if (!monitoringAvailable) return sleeping;
    if (recovering) return RookState.recovering;
    return fromCount(count);
  }

  String get label => switch (this) {
    ready => 'Ready',
    strained => 'Strained',
    injured => 'Injured',
    queasy => 'Queasy',
    vomiting => 'Vomiting',
    recovering => 'Recovering',
    victorious => 'Victorious',
    sleeping => 'Sleeping',
  };

  static const _eyes = 'assets/brand/paper/eye-states/rook-eyes';

  /// Paper eye mark used for each state (user decision 2026-12-13): the
  /// eyes replace the pink brain everywhere in the app.
  String get eyeName => switch (this) {
    ready => 'bright',
    strained => 'locked-in',
    injured => 'glazed',
    queasy => 'drifting',
    vomiting => 'spiral',
    recovering => 'recovering',
    victorious => 'victorious',
    sleeping => 'not-watching',
  };

  /// Static transparent frame, used for reduced motion, backgrounding, or a
  /// Rive failure.
  String get svgAsset => '$_eyes-$eyeName.svg';

  /// Transparent PNG of the same mark, 512 px wide.
  String get pngAsset => '$_eyes-$eyeName-512.png';

  String get floatingCounterAsset => switch (this) {
    ready || strained || injured || queasy || vomiting => pngAsset,
    recovering || victorious || sleeping => throw StateError(
      '$label is not a floating-counter count pose.',
    ),
  };

  /// One Rive file animates every state. Its `Rook` state machine picks the
  /// pose from the `pose` number input.
  static const riveAsset = 'assets/rook/rook-eyes.riv';

  /// Value for the `pose` input of `assets/rook/rook-eyes.riv`.
  int get poseInput => index;
}

class RookRecoveryWindow {
  const RookRecoveryWindow._(this.untilMillis);

  static const durationMillis = 600;
  static const maximumSignalAgeMillis = 2000;

  final int untilMillis;

  static RookRecoveryWindow? fromSignal({
    required int signalAtMillis,
    required int observedAtMillis,
  }) {
    final age = observedAtMillis - signalAtMillis;
    if (signalAtMillis <= 0 || age < 0 || age > maximumSignalAgeMillis) {
      return null;
    }
    return RookRecoveryWindow._(observedAtMillis + durationMillis);
  }

  bool isActiveAt(int nowMillis) => nowMillis < untilMillis;
}
