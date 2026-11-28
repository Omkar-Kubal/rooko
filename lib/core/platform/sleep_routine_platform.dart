import 'package:flutter/services.dart';

enum SleepRoutineStatus {
  disabled,
  needsConsent,
  needsAccessibility,
  serviceUnavailable,
  unsupportedProfile,
  cancelledTonight,
  overlayUnavailable,
  ready,
}

class SleepRoutineTargetStatus {
  const SleepRoutineTargetStatus({
    required this.installed,
    required this.profileSupported,
    this.profileEstimated = false,
  });

  final bool installed;
  final bool profileSupported;

  /// True when recognition uses best-effort markers rather than a validated profile.
  final bool profileEstimated;

  factory SleepRoutineTargetStatus.fromMap(Map<Object?, Object?> map) =>
      SleepRoutineTargetStatus(
        installed: map['installed'] == true,
        profileSupported: map['profileSupported'] == true,
        profileEstimated: map['profileEstimated'] == true,
      );
}

class SleepRoutineSchedule {
  const SleepRoutineSchedule({
    required this.enabled,
    required this.targetAppIds,
    required this.weekdays,
    required this.startMinuteOfDay,
    required this.endMinuteOfDay,
  });

  static const defaults = SleepRoutineSchedule(
    enabled: false,
    targetAppIds: <String>{},
    weekdays: <int>{},
    startMinuteOfDay: 22 * 60,
    endMinuteOfDay: 6 * 60,
  );

  final bool enabled;
  final Set<String> targetAppIds;
  final Set<int> weekdays;
  final int startMinuteOfDay;
  final int endMinuteOfDay;

  bool get hasValidTimes =>
      startMinuteOfDay >= 0 &&
      startMinuteOfDay < 1440 &&
      endMinuteOfDay >= 0 &&
      endMinuteOfDay < 1440 &&
      startMinuteOfDay != endMinuteOfDay;

  Map<String, Object?> toMap() => <String, Object?>{
    'enabled': enabled,
    'targetAppIds': targetAppIds.toList()..sort(),
    'weekdays': weekdays.toList()..sort(),
    'startMinuteOfDay': startMinuteOfDay,
    'endMinuteOfDay': endMinuteOfDay,
  };

  factory SleepRoutineSchedule.fromMap(Map<Object?, Object?> map) {
    final targets = (map['targetAppIds'] as List<Object?>? ?? const <Object?>[])
        .whereType<String>()
        .where((id) => id == 'instagram' || id == 'youtube')
        .toSet();
    final weekdays = (map['weekdays'] as List<Object?>? ?? const <Object?>[])
        .whereType<int>()
        .where((day) => day >= 1 && day <= 7)
        .toSet();
    return SleepRoutineSchedule(
      enabled: map['enabled'] == true,
      targetAppIds: targets,
      weekdays: weekdays,
      startMinuteOfDay:
          map['startMinuteOfDay'] as int? ?? defaults.startMinuteOfDay,
      endMinuteOfDay: map['endMinuteOfDay'] as int? ?? defaults.endMinuteOfDay,
    );
  }
}

class SleepRoutineSnapshot {
  const SleepRoutineSnapshot({
    required this.schedule,
    required this.disclosureAccepted,
    required this.accessibilityEnabled,
    required this.serviceOperational,
    required this.status,
    required this.targets,
    required this.nextWindowStart,
    required this.nextWindowEnd,
  });

  final SleepRoutineSchedule schedule;
  final bool disclosureAccepted;
  final bool accessibilityEnabled;
  final bool serviceOperational;
  final SleepRoutineStatus status;
  final Map<String, SleepRoutineTargetStatus> targets;
  final DateTime? nextWindowStart;
  final DateTime? nextWindowEnd;

  factory SleepRoutineSnapshot.fromMap(Map<Object?, Object?> map) {
    final rawSchedule = map['schedule'];
    final rawTargets = map['targets'];
    final targets = <String, SleepRoutineTargetStatus>{};
    if (rawTargets is Map<Object?, Object?>) {
      for (final entry in rawTargets.entries) {
        if (entry.key is String && entry.value is Map<Object?, Object?>) {
          targets[entry.key! as String] = SleepRoutineTargetStatus.fromMap(
            entry.value! as Map<Object?, Object?>,
          );
        }
      }
    }
    final statusName = map['status'] as String?;
    final status = SleepRoutineStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => SleepRoutineStatus.serviceUnavailable,
    );
    final startMillis = map['nextWindowStartMillis'] as int?;
    final endMillis = map['nextWindowEndMillis'] as int?;
    return SleepRoutineSnapshot(
      schedule: rawSchedule is Map<Object?, Object?>
          ? SleepRoutineSchedule.fromMap(rawSchedule)
          : SleepRoutineSchedule.defaults,
      disclosureAccepted: map['disclosureAccepted'] == true,
      accessibilityEnabled: map['accessibilityEnabled'] == true,
      serviceOperational: map['serviceOperational'] == true,
      status: status,
      targets: targets,
      nextWindowStart: startMillis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(startMillis),
      nextWindowEnd: endMillis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(endMillis),
    );
  }
}

abstract interface class SleepRoutinePlatform {
  Future<SleepRoutineSnapshot> getSnapshot();
  Future<void> saveSchedule(SleepRoutineSchedule schedule);
  Future<void> setDisclosureConsent(bool accepted);
  Future<void> setEnabled(bool enabled);
  Future<DateTime?> cancelCurrentOccurrence();
  Future<bool> openAccessibilitySettings();
}

class MethodChannelSleepRoutinePlatform implements SleepRoutinePlatform {
  const MethodChannelSleepRoutinePlatform({
    this.channel = const MethodChannel(channelName),
  });

  static const channelName = 'com.heykakaa.rooko/sleep_routine_v1';
  final MethodChannel channel;

  @override
  Future<SleepRoutineSnapshot> getSnapshot() async {
    final result = await channel.invokeMapMethod<Object?, Object?>(
      'getSnapshot',
    );
    if (result == null) throw PlatformException(code: 'EMPTY_SNAPSHOT');
    return SleepRoutineSnapshot.fromMap(result);
  }

  @override
  Future<void> saveSchedule(SleepRoutineSchedule schedule) =>
      channel.invokeMethod<void>('saveSchedule', <String, Object?>{
        'schedule': schedule.toMap(),
      });

  @override
  Future<void> setDisclosureConsent(bool accepted) =>
      channel.invokeMethod<void>('setDisclosureConsent', <String, Object?>{
        'accepted': accepted,
      });

  @override
  Future<void> setEnabled(bool enabled) => channel.invokeMethod<void>(
    'setEnabled',
    <String, Object?>{'enabled': enabled},
  );

  @override
  Future<DateTime?> cancelCurrentOccurrence() async {
    final value = await channel.invokeMethod<String>('cancelCurrentOccurrence');
    return value == null ? null : DateTime.tryParse(value);
  }

  @override
  Future<bool> openAccessibilitySettings() async =>
      await channel.invokeMethod<bool>('openAccessibilitySettings') ?? false;
}
