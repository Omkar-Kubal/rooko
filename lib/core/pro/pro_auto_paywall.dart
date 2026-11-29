import 'package:shared_preferences/shared_preferences.dart';

/// Automatic Rooko Pro paywall timing (SRS FR-080). A new user sees it once
/// right after closing the first-run welcome; afterwards it shows on Today at
/// most once every [interval] while Pro is not active. Only the last automatic
/// show time is stored.
abstract final class ProAutoPaywallPolicy {
  static const interval = Duration(days: 8);

  static bool isDue({required DateTime now, required DateTime? lastShown}) {
    if (lastShown == null) return true;
    // A clock moved backwards never causes an early show.
    if (lastShown.isAfter(now)) return false;
    return now.difference(lastShown) >= interval;
  }
}

abstract interface class ProAutoPaywallStore {
  Future<DateTime?> lastShown();
  Future<void> markShown(DateTime at);
}

class SharedPreferencesProAutoPaywallStore implements ProAutoPaywallStore {
  const SharedPreferencesProAutoPaywallStore();

  static const _key = 'rooko_pro_auto_paywall_last_shown_ms';

  @override
  Future<DateTime?> lastShown() async {
    final millis = (await SharedPreferences.getInstance()).getInt(_key);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  @override
  Future<void> markShown(DateTime at) async {
    await (await SharedPreferences.getInstance()).setInt(
      _key,
      at.millisecondsSinceEpoch,
    );
  }
}
