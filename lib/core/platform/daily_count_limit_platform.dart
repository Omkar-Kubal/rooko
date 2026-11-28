import 'package:flutter/services.dart';

enum DailyCountLimitStatus {
  disabled,
  needsConsent,
  needsTracking,
  needsAccessibility,
  serviceUnavailable,
  unavailableTotal,
  recognitionUnavailable,
  pauseUnavailable,
  unblocked,
  reached,
  below,
}

class DailyCountLimitTarget {
  const DailyCountLimitTarget({
    required this.selected,
    required this.available,
    this.installed = false,
    this.estimated = false,
    this.count,
  });
  final bool selected;
  final bool available;
  final bool installed;
  final bool estimated;

  /// Today's counted items for this app; null when unknown or not selected.
  final int? count;

  factory DailyCountLimitTarget.fromMap(Map<Object?, Object?> map) =>
      DailyCountLimitTarget(
        selected: map['selected'] == true,
        available: map['available'] == true,
        installed: map['installed'] == true,
        estimated: map['estimated'] == true,
        count: map['count'] as int?,
      );
}

class DailyCountLimitSnapshot {
  const DailyCountLimitSnapshot({
    required this.enabled,
    required this.limit,
    required this.disclosureAccepted,
    required this.trackingConsent,
    required this.accessibilityEnabled,
    required this.serviceOperational,
    required this.total,
    required this.status,
    required this.targets,
  });

  final bool enabled;
  final int limit;
  final bool disclosureAccepted;
  final bool trackingConsent;
  final bool accessibilityEnabled;
  final bool serviceOperational;
  final int? total;
  final DailyCountLimitStatus status;
  final Map<String, DailyCountLimitTarget> targets;

  DailyCountLimitSnapshot copyWith({
    bool? enabled,
    int? limit,
    bool? disclosureAccepted,
    DailyCountLimitStatus? status,
  }) => DailyCountLimitSnapshot(
    enabled: enabled ?? this.enabled,
    limit: limit ?? this.limit,
    disclosureAccepted: disclosureAccepted ?? this.disclosureAccepted,
    trackingConsent: trackingConsent,
    accessibilityEnabled: accessibilityEnabled,
    serviceOperational: serviceOperational,
    total: total,
    status: status ?? this.status,
    targets: targets,
  );

  factory DailyCountLimitSnapshot.fromMap(Map<Object?, Object?> map) {
    final rawTargets = map['targets'];
    final targets = <String, DailyCountLimitTarget>{};
    if (rawTargets is Map<Object?, Object?>) {
      for (final entry in rawTargets.entries) {
        if (entry.key is String && entry.value is Map<Object?, Object?>) {
          targets[entry.key! as String] = DailyCountLimitTarget.fromMap(
            entry.value! as Map<Object?, Object?>,
          );
        }
      }
    }
    final statusName = map['status'] as String?;
    return DailyCountLimitSnapshot(
      enabled: map['enabled'] == true,
      limit: map['limit'] as int? ?? 100,
      disclosureAccepted: map['disclosureAccepted'] == true,
      trackingConsent: map['trackingConsent'] == true,
      accessibilityEnabled: map['accessibilityEnabled'] == true,
      serviceOperational: map['serviceOperational'] == true,
      total: map['total'] as int?,
      status: DailyCountLimitStatus.values.firstWhere(
        (value) => value.name == statusName,
        orElse: () => DailyCountLimitStatus.unavailableTotal,
      ),
      targets: targets,
    );
  }
}

abstract interface class DailyCountLimitPlatform {
  Future<DailyCountLimitSnapshot> getSnapshot();
  Future<void> saveConfig(bool enabled, int limit);
  Future<void> setEnabled(bool enabled);
  Future<void> setDisclosureConsent(bool accepted);
  Future<void> unblockForToday();
  Future<bool> openAccessibilitySettings();
}

class MethodChannelDailyCountLimitPlatform implements DailyCountLimitPlatform {
  const MethodChannelDailyCountLimitPlatform({
    this.channel = const MethodChannel(channelName),
  });
  static const channelName = 'com.heykakaa.rooko/daily_count_limit_v1';
  final MethodChannel channel;

  @override
  Future<DailyCountLimitSnapshot> getSnapshot() async {
    final result = await channel.invokeMapMethod<Object?, Object?>(
      'getSnapshot',
    );
    if (result == null) throw PlatformException(code: 'EMPTY_SNAPSHOT');
    return DailyCountLimitSnapshot.fromMap(result);
  }

  @override
  Future<void> saveConfig(bool enabled, int limit) =>
      channel.invokeMethod<void>('saveConfig', <String, Object?>{
        'enabled': enabled,
        'limit': limit,
      });

  @override
  Future<void> setEnabled(bool enabled) => channel.invokeMethod<void>(
    'setEnabled',
    <String, Object?>{'enabled': enabled},
  );

  @override
  Future<void> setDisclosureConsent(bool accepted) =>
      channel.invokeMethod<void>('setDisclosureConsent', <String, Object?>{
        'accepted': accepted,
      });

  @override
  Future<void> unblockForToday() =>
      channel.invokeMethod<void>('unblockForToday');

  @override
  Future<bool> openAccessibilitySettings() async =>
      await channel.invokeMethod<bool>('openAccessibilitySettings') ?? false;
}
