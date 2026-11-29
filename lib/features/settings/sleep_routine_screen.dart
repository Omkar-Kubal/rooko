import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/platform/sleep_routine_platform.dart';
import 'focus_tool_accent.dart';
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
    final canceled =
        snapshot?.schedule.enabled == true &&
        snapshot?.status == SleepRoutineStatus.cancelledTonight;
    return ListView(
      shrinkWrap: widget.inBottomSheet,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x6,
        AppSpacing.x2,
        AppSpacing.x6,
        AppSpacing.x8,
      ),
      children: [
        _hero(colors, canceled: canceled, previewStart: previewStart),
        const SizedBox(height: AppSpacing.x6),
        _scheduleSwitch(colors, canceled: canceled),
        if (_snapshot?.schedule.enabled == true &&
            _snapshot?.status == SleepRoutineStatus.needsAccessibility)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _openAccessibilitySettings,
              child: const Text('Open Accessibility settings'),
            ),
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
        const SizedBox(height: AppSpacing.x6),
        _sectionLabel('Pause feeds from'),
        const SizedBox(height: AppSpacing.x1),
        _targetTile(
          'instagram',
          'Instagram Reels',
          'assets/supported-app-icons/instagram.png',
        ),
        _targetTile(
          'youtube',
          'YouTube Shorts',
          'assets/supported-app-icons/youtube-shorts.png',
        ),
        const SizedBox(height: AppSpacing.x4),
        _sectionLabel('Days'),
        const SizedBox(height: AppSpacing.x3),
        Row(
          children: [
            for (var day = 1; day <= 7; day++) ...[
              if (day > 1) const SizedBox(width: 6),
              Expanded(child: _dayToggle(day, colors)),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.x6),
        _sectionLabel('Time'),
        const SizedBox(height: AppSpacing.x3),
        Row(
          children: [
            Expanded(
              child: _timeTile(
                'Starts',
                _schedule.startMinuteOfDay,
                start: true,
              ),
            ),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: _timeTile('Ends', _schedule.endMinuteOfDay, start: false),
            ),
          ],
        ),
        if (previewStart != null && previewEnd != null && !canceled) ...[
          const SizedBox(height: AppSpacing.x3),
          Text(
            'Next: ${_formatDay(previewStart)} ${_formatTime(previewStart)} – ${_formatDay(previewEnd)} ${_formatTime(previewEnd)}',
            textAlign: TextAlign.center,
            style: AppTypography.supporting.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.x6),
        Text(
          canceled ? 'Turning the schedule off and on restores tonight.' : 'Cancel tonight skips one night. Your weekly schedule stays on.',
          textAlign: TextAlign.center,
          style: AppTypography.supporting.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.x3),
        SizedBox(
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: FocusToolAccentStyle.text(
                context,
                FocusToolAccent.combined,
              ),
              foregroundColor: FocusToolAccentStyle.onAccent(context),
              disabledBackgroundColor: colors.onSurface.withValues(alpha: 0.38),
              shape: const StadiumBorder(),
              textStyle: AppTypography.button,
            ),
            onPressed: _busy ? null : _saveChanges,
            child: _busy
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: FocusToolAccentStyle.onAccent(context),
                    ),
                  )
                : const Text('Save changes'),
          ),
        ),
      ],
    );
  }

  /// Neutral fill for unselected day toggles and time tiles in each theme.
  Color _quietFill() => Theme.of(context).brightness == Brightness.dark
      ? AppColors.accentDark
      : AppColors.dividerLight;

  Widget _sectionLabel(String title) => Text(
    title.toUpperCase(),
    style: AppTypography.supporting.copyWith(
      color: FocusToolAccentStyle.text(context, FocusToolAccent.combined),
      fontWeight: FontWeight.w600,
    ),
  );

  Widget _hero(
    ColorScheme colors, {
    required bool canceled,
    required DateTime? previewStart,
  }) {
    final range =
        '${_formatMinute(_schedule.startMinuteOfDay)} – ${_formatMinute(_schedule.endMinuteOfDay)}';
    final enabled = _snapshot?.schedule.enabled == true;
    final String headline;
    String? detail;
    if (!enabled) {
      headline = 'Sleep Routine is off';
    } else if (canceled) {
      headline = 'Tonight’s pause is canceled';
      if (previewStart != null) {
        detail =
            'Resumes ${_formatDay(previewStart)} · ${_formatTime(previewStart)}';
      }
    } else {
      headline = [
        if (previewStart != null) _dayLabel(previewStart),
        _durationLabel(),
      ].join(' · ');
      final status = _snapshot?.status;
      detail = status == null || status == SleepRoutineStatus.ready
          ? 'Reels and Shorts pause during this time'
          : _statusText(_snapshot);
    }
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.x4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              range,
              maxLines: 1,
              style: AppTypography.metric.copyWith(
                fontSize: 48,
                height: 56 / 48,
                color: canceled || !enabled
                    ? colors.onSurfaceVariant
                    : FocusToolAccentStyle.text(
                        context,
                        FocusToolAccent.combined,
                      ),
                decoration: canceled ? TextDecoration.lineThrough : null,
                decorationThickness: 2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: AppTypography.button.copyWith(
              fontWeight: canceled ? FontWeight.w600 : FontWeight.w400,
              color: canceled ? colors.onSurface : colors.onSurfaceVariant,
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: AppSpacing.x1),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: AppTypography.supporting.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _scheduleSwitch(ColorScheme colors, {required bool canceled}) =>
      MergeSemantics(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Schedule on',
                    style: AppTypography.cardTitle.copyWith(
                      color: FocusToolAccentStyle.text(
                        context,
                        FocusToolAccent.combined,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    canceled
                        ? 'Your weekly schedule stays on'
                        : 'Pauses only a recognized feed',
                    style: AppTypography.supporting.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: _schedule.enabled,
              onChanged: _busy ? null : _toggleEnabled,
            ),
          ],
        ),
      );

  Widget _dayToggle(int day, ColorScheme colors) {
    final selected = _schedule.weekdays.contains(day);
    return Semantics(
      button: true,
      selected: selected,
      label: _fullWeekday(day),
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.onSurface : _quietFill(),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _toggleWeekday(day, !selected),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                _weekdayLabels[day - 1],
                style: AppTypography.button.copyWith(
                  color: selected ? colors.surface : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _targetTile(String appId, String title, String asset) {
    final colors = Theme.of(context).colorScheme;
    final selected = _schedule.targetAppIds.contains(appId);
    final target = _snapshot?.targets[appId];
    final String? note = target == null
        ? null
        : !target.installed
        ? 'Not installed'
        : !target.profileSupported
        ? 'This version is not supported'
        : target.profileEstimated
        ? 'Estimated recognition'
        : null;
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: selected,
      onChanged: (value) => _toggleTarget(appId, value == true),
      secondary: Image.asset(
        asset,
        width: 28,
        height: 28,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
      title: Text(
        title,
        style: AppTypography.cardTitle.copyWith(
          color: FocusToolAccentStyle.text(
            context,
            appId == 'instagram'
                ? FocusToolAccent.instagram
                : FocusToolAccent.youtube,
          ),
        ),
      ),
      subtitle: note == null
          ? null
          : Text(
              note,
              style: AppTypography.supporting.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
    );
  }

  Widget _timeTile(String label, int minute, {required bool start}) {
    final colors = Theme.of(context).colorScheme;
    return TextButton(
      onPressed: _busy ? null : () => _chooseTime(start: start),
      style: TextButton.styleFrom(
        foregroundColor: colors.onSurface,
        backgroundColor: _quietFill(),
        minimumSize: const Size.fromHeight(72),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
        alignment: Alignment.centerLeft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.supporting.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _formatMinute(minute),
            style: AppTypography.pageTitle.copyWith(
              color: FocusToolAccentStyle.text(
                context,
                FocusToolAccent.combined,
              ),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  String _formatMinute(int minute) =>
      TimeOfDay(hour: minute ~/ 60, minute: minute % 60).format(context);

  String _durationLabel() {
    final minutes =
        (_schedule.endMinuteOfDay - _schedule.startMinuteOfDay + 1440) % 1440;
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) return '$rest min';
    return rest == 0 ? '$hours h' : '$hours h $rest min';
  }

  String _dayLabel(DateTime start) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(start.year, start.month, start.day);
    if (day == today) return 'Tonight';
    if (day == today.add(const Duration(days: 1))) return 'Tomorrow';
    return _formatDay(start);
  }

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
        ? const Center(heightFactor: 1, child: CircularProgressIndicator())
        : _error != null && _snapshot == null
        ? Center(
            heightFactor: 1,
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
            mainAxisSize: MainAxisSize.min,
            children: [
              const FocusToolSheetHeader(
                title: 'Sleep routine',
                accent: FocusToolAccent.combined,
              ),
              Flexible(fit: FlexFit.loose, child: body),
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
