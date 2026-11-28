import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/platform/sleep_routine_platform.dart';
import 'focus_tool_sheet_header.dart';

class SleepRoutineScreen extends StatefulWidget {
  const SleepRoutineScreen({
    super.key,
    this.inBottomSheet = false,
    this.platform = const MethodChannelSleepRoutinePlatform(),
  });

  final bool inBottomSheet;
  final SleepRoutinePlatform platform;

  @override
  State<SleepRoutineScreen> createState() => _SleepRoutineScreenState();
}

class _SleepRoutineScreenState extends State<SleepRoutineScreen>
    with WidgetsBindingObserver {
  SleepRoutineSnapshot? _snapshot;
  SleepRoutineSchedule _schedule = SleepRoutineSchedule.defaults;
  bool _loading = true;
  bool _busy = false;
  bool _pendingEnable = false;
  String? _error;

  static const _weekdayLabels = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh(afterSettings: true);
  }

  Future<void> _refresh({bool afterSettings = false}) async {
    final pendingSchedule = _schedule;
    final finishingEnable = afterSettings && _pendingEnable;
    try {
      final snapshot = await widget.platform.getSnapshot();
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        if (!finishingEnable) _schedule = snapshot.schedule;
        _loading = false;
        _error = null;
      });
      if (finishingEnable) {
        _pendingEnable = false;
        if (snapshot.accessibilityEnabled && snapshot.serviceOperational) {
          await widget.platform.saveSchedule(
            _withEnabled(pendingSchedule, true),
          );
          await _refresh();
        } else if (mounted) {
          setState(() {
            _schedule = _withEnabled(pendingSchedule, false);
            _error = snapshot.accessibilityEnabled
                ? 'Rooko Accessibility is not running yet. Return after it starts.'
                : 'Enable Rooko Accessibility to use this schedule.';
          });
        }
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        if (finishingEnable) {
          _pendingEnable = false;
          _schedule = _withEnabled(pendingSchedule, false);
        }
        _loading = false;
        _error = error.message ?? 'Sleep Routine could not be loaded.';
      });
    }
  }

  Future<void> _chooseTime({required bool start}) async {
    final minute = start
        ? _schedule.startMinuteOfDay
        : _schedule.endMinuteOfDay;
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      helpText: start ? 'Choose start time' : 'Choose end time',
    );
    if (selected == null || !mounted) return;
    final value = selected.hour * 60 + selected.minute;
    setState(() {
      _schedule = start
          ? SleepRoutineSchedule(
              enabled: _schedule.enabled,
              targetAppIds: _schedule.targetAppIds,
              weekdays: _schedule.weekdays,
              startMinuteOfDay: value,
              endMinuteOfDay: _schedule.endMinuteOfDay,
            )
          : SleepRoutineSchedule(
              enabled: _schedule.enabled,
              targetAppIds: _schedule.targetAppIds,
              weekdays: _schedule.weekdays,
              startMinuteOfDay: _schedule.startMinuteOfDay,
              endMinuteOfDay: value,
            );
      _error = _schedule.hasValidTimes
          ? null
          : 'Choose different start and end times.';
    });
  }

  void _toggleTarget(String appId, bool selected) {
    final targets = {..._schedule.targetAppIds};
    if (selected) {
      targets.add(appId);
    } else {
      targets.remove(appId);
    }
    setState(() {
      _schedule = SleepRoutineSchedule(
        enabled: _schedule.enabled,
        targetAppIds: targets,
        weekdays: _schedule.weekdays,
        startMinuteOfDay: _schedule.startMinuteOfDay,
        endMinuteOfDay: _schedule.endMinuteOfDay,
      );
    });
  }

  void _toggleWeekday(int day, bool selected) {
    final weekdays = {..._schedule.weekdays};
    if (selected) {
      weekdays.add(day);
    } else {
      weekdays.remove(day);
    }
    setState(() {
      _schedule = SleepRoutineSchedule(
        enabled: _schedule.enabled,
        targetAppIds: _schedule.targetAppIds,
        weekdays: weekdays,
        startMinuteOfDay: _schedule.startMinuteOfDay,
        endMinuteOfDay: _schedule.endMinuteOfDay,
      );
    });
  }

  Future<void> _saveChanges() async {
    if (!_schedule.hasValidTimes) {
      setState(() => _error = 'Choose different start and end times.');
      return;
    }
    if (_schedule.enabled &&
        (_schedule.targetAppIds.isEmpty || _schedule.weekdays.isEmpty)) {
      setState(() => _error = 'Choose at least one app and one day.');
      return;
    }
    if (_schedule.enabled) {
      await _enableSchedule();
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.platform.saveSchedule(_withEnabled(_schedule, false));
      await _refresh();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Could not save schedule.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleEnabled(bool enabled) async {
    if (!enabled) {
      setState(() => _busy = true);
      try {
        await widget.platform.setEnabled(false);
        await _refresh();
      } on PlatformException catch (error) {
        if (mounted) {
          setState(
            () => _error = error.message ?? 'Could not turn off routine.',
          );
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    await _enableSchedule();
  }

  Future<void> _enableSchedule() async {
    if (!_schedule.hasValidTimes ||
        _schedule.targetAppIds.isEmpty ||
        _schedule.weekdays.isEmpty) {
      setState(
        () => _error = 'Choose apps, days, and different start and end times.',
      );
      return;
    }
    final draft = _withEnabled(_schedule, true);
    setState(() {
      _schedule = draft;
      _busy = true;
      _error = null;
    });
    try {
      final snapshot = await widget.platform.getSnapshot();
      if (!snapshot.disclosureAccepted) {
        final accepted = await _showDisclosure();
        if (!accepted) {
          if (mounted) {
            setState(() => _schedule = _withEnabled(draft, false));
          }
          return;
        }
        await widget.platform.setDisclosureConsent(true);
      }

      final latest = await widget.platform.getSnapshot();
      if (!latest.accessibilityEnabled) {
        _pendingEnable = true;
        final opened = await widget.platform.openAccessibilitySettings();
        if (!opened) {
          _pendingEnable = false;
          if (mounted) {
            setState(() {
              _schedule = _withEnabled(draft, false);
              _error = 'Android Accessibility Settings could not open.';
            });
          }
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Enable Rooko Accessibility, then return here.'),
            ),
          );
        }
        return;
      }
      if (!latest.serviceOperational) {
        if (mounted) {
          setState(() {
            _schedule = _withEnabled(draft, false);
            _error = 'Rooko Accessibility is not running yet. Return after it starts.';
          });
        }
        return;
      }
      await widget.platform.saveSchedule(draft);
      await _refresh();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() {
          _schedule = _withEnabled(draft, false);
          _error = error.message ?? 'Sleep Routine could not be enabled.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  SleepRoutineSchedule _withEnabled(
    SleepRoutineSchedule schedule,
    bool enabled,
  ) => SleepRoutineSchedule(
    enabled: enabled,
    targetAppIds: schedule.targetAppIds,
    weekdays: schedule.weekdays,
    startMinuteOfDay: schedule.startMinuteOfDay,
    endMinuteOfDay: schedule.endMinuteOfDay,
  );

  bool _sameScheduleDefinition(
    SleepRoutineSchedule first,
    SleepRoutineSchedule second,
  ) =>
      first.targetAppIds.length == second.targetAppIds.length &&
      first.targetAppIds.containsAll(second.targetAppIds) &&
      first.weekdays.length == second.weekdays.length &&
      first.weekdays.containsAll(second.weekdays) &&
      first.startMinuteOfDay == second.startMinuteOfDay &&
      first.endMinuteOfDay == second.endMinuteOfDay;

  Future<bool> _showDisclosure() async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Sleep Routine', style: AppTypography.sectionTitle),
          content: const SingleChildScrollView(
            child: Text(
              'While Sleep Routine is enabled, Rooko briefly checks foreground '
              'app changes so it can remove the pause when you leave Instagram '
              'or YouTube. It checks visible resource identifiers only inside '
              'selected, supported Reels or Shorts feeds. For app versions '
              'without a validated profile, feed recognition is estimated, so '
              'a pause can occasionally miss a feed or appear on another '
              'Instagram or YouTube screen; Cancel tonight ends it. '
              'Foreground app names '
              'used for this check are not added to tracking records, analytics, '
              'or logs. Rooko does not save or send posts, messages, titles, or '
              'screen content. This '
              'does not create count or observed-time records. Your schedule '
              'and canceled nights stay on this device. You can turn the '
              'routine off or revoke Accessibility at any time.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Agree and continue'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _openAccessibilitySettings() async {
    try {
      final opened = await widget.platform.openAccessibilitySettings();
      if (!opened && mounted) {
        setState(
          () => _error = 'Android Accessibility Settings could not open.',
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.message ?? 'Could not open Android Settings.',
        );
      }
    }
  }

  DateTime? _nextWindowStart() {
    final snapshot = _snapshot;
    if (snapshot != null &&
        _sameScheduleDefinition(_schedule, snapshot.schedule)) {
      return snapshot.nextWindowStart;
    }
    if (_schedule.weekdays.isEmpty) return null;
    final now = DateTime.now();
    for (var offset = -1; offset <= 14; offset++) {
      final date = DateTime(now.year, now.month, now.day + offset);
      if (!_schedule.weekdays.contains(date.weekday)) continue;
      final start = DateTime(
        date.year,
        date.month,
        date.day,
        _schedule.startMinuteOfDay ~/ 60,
        _schedule.startMinuteOfDay % 60,
      );
      final endDayOffset = _schedule.endMinuteOfDay < _schedule.startMinuteOfDay
          ? 1
          : 0;
      final endDate = DateTime(date.year, date.month, date.day + endDayOffset);
      final end = DateTime(
        endDate.year,
        endDate.month,
        endDate.day,
        _schedule.endMinuteOfDay ~/ 60,
        _schedule.endMinuteOfDay % 60,
      );
      if (!now.isBefore(start) && now.isBefore(end)) return start;
      if (end.isAfter(now)) return start;
    }
    return null;
  }

  String _statusText(SleepRoutineSnapshot? snapshot) {
    if (snapshot == null) return 'Sleep Routine status is unavailable.';
    if (!snapshot.schedule.enabled) return 'Sleep Routine is off.';
    return switch (snapshot.status) {
      SleepRoutineStatus.disabled => 'Sleep Routine is off.',
      SleepRoutineStatus.needsConsent =>
        'Review the Sleep Routine disclosure to enable it.',
      SleepRoutineStatus.needsAccessibility =>
        'Enable Rooko Accessibility to use this schedule.',
      SleepRoutineStatus.serviceUnavailable =>
        'Rooko Accessibility is not running.',
      SleepRoutineStatus.unsupportedProfile => 'A selected app version is not supported, so its feed will not be paused.',
      SleepRoutineStatus.cancelledTonight =>
        'Tonight’s pause is canceled. Your weekly schedule stays on.',
      SleepRoutineStatus.overlayUnavailable =>
        'The pause surface could not be shown.',
      SleepRoutineStatus.ready => 'Only recognized Reels and Shorts feeds are paused during this schedule.',
    };
  }

  Widget _buildEditor(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final previewStart = _nextWindowStart();
    final snapshot = _snapshot;
    final previewEnd = previewStart == null
        ? null
        : snapshot != null &&
              _sameScheduleDefinition(_schedule, snapshot.schedule)
        ? snapshot.nextWindowEnd
        : DateTime(
            previewStart.year,
            previewStart.month,
            previewStart.day +
                (_schedule.endMinuteOfDay < _schedule.startMinuteOfDay ? 1 : 0),
            _schedule.endMinuteOfDay ~/ 60,
            _schedule.endMinuteOfDay % 60,
          );
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x4,
        AppSpacing.x2,
        AppSpacing.x4,
        AppSpacing.x8,
      ),
      children: [
        Semantics(
          liveRegion: true,
          child: Card(
            color: colors.surfaceContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_statusText(_snapshot), style: AppTypography.body),
                  if (_snapshot?.schedule.enabled == true &&
                      _snapshot?.status ==
                          SleepRoutineStatus.needsAccessibility) ...[
                    const SizedBox(height: AppSpacing.x2),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: colors.onSurface,
                      ),
                      onPressed: _openAccessibilitySettings,
                      child: const Text('Open Accessibility settings'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x4),
        Text('Pause short-form feeds from', style: AppTypography.cardTitle),
        const SizedBox(height: AppSpacing.x2),
        _targetTile(
          'instagram',
          'Instagram',
          'assets/supported-app-icons/instagram.png',
        ),
        _targetTile(
          'youtube',
          'YouTube Shorts',
          'assets/supported-app-icons/youtube-shorts.png',
        ),
        const SizedBox(height: AppSpacing.x4),
        Text('Days', style: AppTypography.cardTitle),
        const SizedBox(height: AppSpacing.x2),
        Wrap(
          spacing: AppSpacing.x2,
          runSpacing: AppSpacing.x2,
          children: [
            for (var day = 1; day <= 7; day++)
              FilterChip(
                label: Text(_weekdayLabels[day - 1]),
                tooltip: _fullWeekday(day),
                selected: _schedule.weekdays.contains(day),
                // The filled, outline-free selected style marks the day; a
                // checkmark widened the chip and wrapped it to a new row.
                showCheckmark: false,
                onSelected: (selected) => _toggleWeekday(day, selected),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.x4),
        Text('Schedule', style: AppTypography.cardTitle),
        const SizedBox(height: AppSpacing.x2),
        Card(
          color: colors.surfaceContainer,
          child: Column(
            children: [
              _timeTile('Start', _schedule.startMinuteOfDay, start: true),
              const Divider(height: 1, indent: 64),
              _timeTile('End', _schedule.endMinuteOfDay, start: false),
            ],
          ),
        ),
        if (previewStart != null && previewEnd != null) ...[
          const SizedBox(height: AppSpacing.x3),
          Text(
            'Next: ${_formatDay(previewStart)} ${_formatTime(previewStart)} – ${_formatDay(previewEnd)} ${_formatTime(previewEnd)}',
            style: AppTypography.supporting.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.x3),
        Text(
          'Cancel tonight skips only that scheduled occurrence. Future weeks stay scheduled.',
          style: AppTypography.supporting.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.x3),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Enable schedule'),
          subtitle: const Text(
            'Pauses only a recognized Reels or Shorts feed.',
          ),
          value: _schedule.enabled,
          onChanged: _busy ? null : _toggleEnabled,
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.x2),
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: AppTypography.supporting.copyWith(color: colors.error),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.x3),
        FilledButton(
          onPressed: _busy ? null : _saveChanges,
          child: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save changes'),
        ),
      ],
    );
  }

  Widget _targetTile(String appId, String title, String asset) {
    final selected = _schedule.targetAppIds.contains(appId);
    final target = _snapshot?.targets[appId];
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: selected,
      onChanged: (value) => _toggleTarget(appId, value == true),
      secondary: Image.asset(
        asset,
        width: 32,
        height: 32,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
      title: Text(title),
      subtitle: selected && target != null
          ? !target.installed
                ? const Text('This app is not installed.')
                : !target.profileSupported
                ? const Text(
                    'This installed version is not currently supported.',
                  )
                : target.profileEstimated
                ? const Text(
                    'Feed recognition is estimated for this version.',
                  )
                : null
          : null,
    );
  }

  Widget _timeTile(String label, int minute, {required bool start}) => ListTile(
    minVerticalPadding: AppSpacing.x2,
    title: Text(label),
    trailing: TextButton(
      onPressed: _busy ? null : () => _chooseTime(start: start),
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.onSurface,
      ),
      child: Text(
        TimeOfDay(hour: minute ~/ 60, minute: minute % 60).format(context),
        style: AppTypography.button,
      ),
    ),
  );

  String _fullWeekday(int day) {
    final date = DateTime(2024, 1, 1 + day - 1);
    return MaterialLocalizations.of(context).formatFullDate(date);
  }

  String _formatDay(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);

  String _formatTime(DateTime date) =>
      TimeOfDay.fromDateTime(date).format(context);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null && _snapshot == null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, style: AppTypography.body),
                  const SizedBox(height: AppSpacing.x3),
                  TextButton(onPressed: _refresh, child: const Text('Retry')),
                ],
              ),
            ),
          )
        : _buildEditor(context);

    if (widget.inBottomSheet) {
      return Material(
        color: colors.surface,
        child: SafeArea(
          child: Column(
            children: [
              const FocusToolSheetHeader(title: 'Sleep routine'),
              Expanded(child: body),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.maybePop(context),
          icon: const AppIcon(icon: AppIcons.back, semanticLabel: 'Back'),
        ),
        title: Text('Sleep routine', style: AppTypography.pageTitle),
      ),
      body: SafeArea(child: body),
    );
  }
}
