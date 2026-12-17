import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:hello/models/study_models.dart';
import 'package:hello/screen/another_screen.dart';
import 'package:hello/screen/focus_history.dart';
import 'package:hello/screen/focus_timer.dart';
import 'package:hello/screen/settings.dart';
import 'package:hello/screen/task_editor.dart';
import 'package:hello/state/study_state.dart';
import 'package:hello/widgets/common.dart';
import 'package:hello/widgets/lake_painter.dart';

// 心情选择
// 子组件接收当前值，通过回调把新选择传回去。
// 状态由 StudyState 持有，切换底部标签时不会重置。
class MoodSelector extends StatelessWidget {
  const MoodSelector({super.key, required this.value, required this.onChanged});
  final Mood? value;
  final ValueChanged<Mood?> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              value == null
                  ? 'How are you feeling?'
                  : 'Feeling ${value!.label.toLowerCase()}',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children: [
                for (final mood in Mood.values)
                  ChoiceChip(
                    key: ValueKey('mood-${mood.name}'),
                    avatar: Icon(
                      mood.icon,
                      size: 20,
                      color: mood == value ? colors.onPrimary : colors.primary,
                    ),
                    showCheckmark: false,
                    label: Text(mood.label),
                    selectedColor: colors.primary,
                    labelStyle: TextStyle(
                      fontSize: 13,
                      color: mood == value
                          ? colors.onPrimary
                          : colors.onSurface,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 5,
                    ),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 5),
                    selected: mood == value,
                    onSelected: (selected) => onChanged(selected ? mood : null),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// 学习看板。个人头像和姓名在页首，数据来自本机记录。
class ProfileHeading extends StatelessWidget {
  const ProfileHeading({super.key, required this.data});
  final StudyState data;
  @override
  Widget build(BuildContext context) {
    final day = DateTime.now();
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => EditProfile(data: data)),
      ),
      child: Row(
        children: [
          StudentAvatar(photo: data.photo, radius: 19),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${dayNames[day.weekday - 1]}, ${day.day} ${monthNames[day.month - 1]}  ·  ${data.role}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusCover extends StatelessWidget {
  const _FocusCover({required this.data});
  final StudyState data;
  @override
  Widget build(BuildContext context) {
    final run = data.activeFocus;
    final done = data.review;
    final label = done != null
        ? 'Session complete'
        : run == null
        ? 'Focus timer'
        : run.running
        ? 'Focusing'
        : 'Paused';
    final action = done != null
        ? 'Review'
        : run != null
        ? 'View timer'
        : 'Set timer';
    return GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTap: () => openTimer(context, data),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: LakePainter(night: data.dark)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        done != null
                            ? Icons.check_circle_outline_rounded
                            : Icons.timer_outlined,
                        size: 18,
                        color: const Color(0xFFE2F2D3),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Color(0xFFE2F2D3),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  FractionallySizedBox(
                    widthFactor: 0.61,
                    alignment: Alignment.centerLeft,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ValueListenableBuilder<int>(
                          valueListenable: data.focusSeconds,
                          builder: (context, seconds, _) => Text(
                            done != null
                                ? '${done.minutes} min'
                                : asClock(
                                    run != null
                                        ? seconds
                                        : data.lastMinutes * 60,
                                  ),
                            key: const Key('home-clock'),
                            style: const TextStyle(
                              fontSize: 52,
                              letterSpacing: -2,
                              height: 1.14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              fontFeatures: [ui.FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('open-focus'),
                    onPressed: () => openTimer(context, data),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE4F7BC),
                      foregroundColor: const Color(0xFF123E32),
                      textStyle: const TextStyle(
                        fontFamily: 'Roboto',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    icon: Icon(
                      done != null
                          ? Icons.edit_note_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(action),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayPanel extends StatelessWidget {
  const _TodayPanel({required this.data, required this.onPlanner});
  final StudyState data;
  final VoidCallback onPlanner;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = data.scheduled(now);
    final next = today.where((t) => !t.complete).firstOrNull;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final course = data.courseById(next?.courseId);
    final canLink = data.activeFocus == null && data.review == null;
    Future<void> add() async {
      final scheduled = await Navigator.push<DateTime>(
        context,
        MaterialPageRoute(
          builder: (_) => TaskEditor(day: now, data: data),
        ),
      );
      if (!context.mounted || scheduled == null) return;
      if (!DateUtils.isSameDay(now, scheduled)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Task saved for ${shortDate(scheduled)}')),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                "Today's plan",
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.45,
                ),
              ),
            ),
            TextButton(
              key: const Key('today-planner'),
              onPressed: onPlanner,
              child: const Text('Planner'),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Material(
          color: scheme.surfaceContainerLow,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            key: const Key('next-task'),
            onTap: next == null ? add : onPlanner,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      next == null
                          ? Icons.event_available_outlined
                          : Icons.calendar_month_outlined,
                      color: scheme.onPrimaryContainer,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          next?.title ??
                              (today.isEmpty
                                  ? 'Plan a study task'
                                  : 'All tasks complete'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          next == null
                              ? '${data.completedOn(now)} of ${data.dailyGoal} tasks done today'
                              : [
                                  TimeOfDay.fromDateTime(next.when)
                                      .format(context),
                                  ?course?.title,
                                ].join('  ·  '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('task-action'),
                    onPressed: next == null
                        ? add
                        : canLink
                        ? () => openTimer(context, data, taskId: next.id)
                        : onPlanner,
                    tooltip: next == null
                        ? 'Add task'
                        : canLink
                        ? 'Focus on this task'
                        : 'Open planner',
                    icon: Icon(
                      next == null
                          ? Icons.add_circle_outline
                          : canLink
                          ? Icons.play_circle_outline_rounded
                          : Icons.chevron_right,
                      color: scheme.primary,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.data,
    required this.onCourses,
    required this.onSaved,
    required this.onPlanner,
  });
  final StudyState data;
  final VoidCallback onCourses;
  final VoidCallback onSaved;
  final VoidCallback onPlanner;

  @override
  Widget build(BuildContext context) {
    return PageList(
      id: 'home',
      children: [
        if (data.about.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(data.about),
          ),
        _FocusCover(data: data),
        FocusSummary(data: data),
        const SizedBox(height: 6),
        _TodayPanel(data: data, onPlanner: onPlanner),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.flag_rounded,
                fill: const Color(0xFFFFF0B5),
                ink: const Color(0xFF9B4420),
                value: '${data.percent}%',
                label: 'Progress',
                onTap: onCourses,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                icon: Icons.menu_book_rounded,
                fill: const Color(0xFFDFF1E8),
                ink: const Color(0xFF196454),
                value: '${data.done}/${data.total}',
                label: 'Lessons',
                onTap: onCourses,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                icon: Icons.favorite_rounded,
                fill: const Color(0xFFF9E3E8),
                ink: const Color(0xFFA33A60),
                value: '${data.savedCount}',
                label: 'Saved',
                onTap: onSaved,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        MoodSelector(value: data.mood, onChanged: data.selectMood),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'My courses',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(onPressed: onCourses, child: const Text('View all')),
          ],
        ),
        const SizedBox(height: 6),
        if (data.catalog.isEmpty)
          OutlinedButton.icon(
            onPressed: onCourses,
            icon: const Icon(Icons.add),
            label: const Text('Create your first course'),
          ),
        for (final c in data.catalog.take(2))
          CourseTile(data: data, course: c, source: 'home'),
      ],
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.fill,
    required this.ink,
    required this.value,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final Color fill, ink;
  final String value, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = theme.colorScheme.surfaceContainerHigh;
    return Material(
      color: dark ? Color.alphaBlend(ink.withAlpha(66), surface) : fill,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: dark ? fill : ink, size: 21),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: dark
                        ? theme.colorScheme.onSurface
                        : const Color(0xFF202820),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: dark
                      ? theme.colorScheme.onSurfaceVariant
                      : const Color(0xFF384238),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
