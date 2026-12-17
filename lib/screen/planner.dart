import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hello/models/study_models.dart';
import 'package:hello/screen/focus_history.dart';
import 'package:hello/screen/task_editor.dart';
import 'package:hello/state/study_state.dart';
import 'package:hello/theme/app_theme.dart';
import 'package:hello/widgets/common.dart';

// 计划页。按周浏览，点月份可直接选择其他日期。
class PlannerPage extends StatefulWidget {
  const PlannerPage({super.key, required this.data});
  final StudyState data;
  @override
  State<PlannerPage> createState() => PlannerPageState();
}

class PlannerPageState extends State<PlannerPage> {
  DateTime selected = DateUtils.dateOnly(DateTime.now());
  bool report = false;
  final scroll = ScrollController(keepScrollOffset: false);

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void changeDay(DateTime old, DateTime now) {
    setState(() {
      if (DateUtils.isSameDay(old, selected)) {
        selected = DateUtils.dateOnly(now);
      }
    });
  }

  void jumpTo(DateTime date) {
    setState(() {
      selected = DateUtils.dateOnly(date);
      report = false;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> edit([StudyTask? task]) async {
    final chosen = await Navigator.push<DateTime>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TaskEditor(data: widget.data, day: selected, original: task),
      ),
    );
    if (mounted && chosen != null) jumpTo(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final now = DateTime.now();
    final today = DateUtils.isSameDay(selected, now);
    final tasks = data.scheduled(selected);
    final past = data.overdue(now);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final monday = dayPlus(selected, 1 - selected.weekday);
    final labelStyle = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final header = today ? 'Today' : shortDate(selected);
    return PageList(
      id: 'planner',
      controller: scroll,
      children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Schedule')),
            ButtonSegment(value: true, label: Text('Progress')),
          ],
          selected: {report},
          onSelectionChanged: (value) => setState(() => report = value.first),
        ),
        const SizedBox(height: 14),
        _DailyCard(data: data, day: now),
        const SizedBox(height: 14),
        if (report)
          ProgressReport(data: data, day: now)
        else ...[
          Row(
            children: [
              IconButton(
                key: const Key('prev-week'),
                tooltip: 'Previous week',
                onPressed: () => jumpTo(dayPlus(selected, -7)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: TextButton.icon(
                  key: const Key('calendar'),
                  onPressed: () async {
                    final result = await chooseDay(context, selected);
                    if (result != null && mounted) jumpTo(result);
                  },
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: Text(
                    '${monthNames[selected.month - 1]} ${selected.year}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const Key('next-week'),
                tooltip: 'Next week',
                onPressed: () => jumpTo(dayPlus(selected, 7)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: [
              for (int i = 0; i < 7; i++)
                Expanded(child: dayButton(context, dayPlus(monday, i))),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              Text(header, style: labelStyle),
              FilledButton.icon(
                key: const Key('add-task'),
                onPressed: () => edit(),
                icon: const Icon(Icons.add, size: 19),
                label: const Text('Add task'),
              ),
            ],
          ),
          if (!today)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('today'),
                onPressed: () => jumpTo(now),
                icon: const Icon(Icons.today_outlined, size: 18),
                label: const Text('Back to today'),
              ),
            ),
          const SizedBox(height: 8),
          if (tasks.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.event_available_outlined,
                    size: 32,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No tasks planned',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap Add task to plan a study session.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          for (final t in tasks) taskRow(context, t),
          if (today && past.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Earlier tasks · ${past.length}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final t in past) taskRow(context, t, showDate: true),
          ],
        ],
      ],
    );
  }

  Widget taskRow(
    BuildContext context,
    StudyTask task, {
    bool showDate = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final title = widget.data.courseById(task.courseId)?.title;
    final time = TimeOfDay.fromDateTime(task.when).format(context);
    final meta = [
      if (showDate) shortDate(task.when),
      time,
      ?title,
    ].join('  ·  ');
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        key: ValueKey('task-${task.id}'),
        onTap: () => edit(task),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 12, 12, 12),
          child: Row(
            children: [
              Checkbox(
                key: ValueKey('check-${task.id}'),
                semanticLabel: 'Complete ${task.title}',
                value: task.complete,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                onChanged: (value) =>
                    widget.data.checkTask(task, value == true),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        decoration: task.complete
                            ? TextDecoration.lineThrough
                            : null,
                        color: task.complete
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (task.remind && !task.complete) ...[
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 16,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 3),
                        ],
                        Expanded(
                          child: Text(
                            meta,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: scheme.outline, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget dayButton(BuildContext context, DateTime date) {
    final scheme = Theme.of(context).colorScheme;
    final chosen = DateUtils.isSameDay(date, selected);
    final current = DateUtils.isSameDay(date, DateTime.now());
    final tasks = widget.data.scheduled(date);
    final finished = tasks.isNotEmpty && tasks.every((t) => t.complete);
    final ink = chosen ? scheme.onPrimary : scheme.onSurface;
    return Semantics(
      button: true,
      selected: chosen,
      label: '${shortDate(date)}, ${tasks.length} tasks',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: chosen
              ? scheme.primary
              : current
              ? scheme.primaryContainer
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('week-${date.weekday}'),
            onTap: () => jumpTo(date),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      dayNames[date.weekday - 1],
                      style: TextStyle(
                        color: ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${date.day}',
                      style: TextStyle(
                        fontSize: 17,
                        color: ink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 12,
                    child: finished
                        ? Icon(Icons.check_rounded, size: 13, color: ink)
                        : tasks.isEmpty
                        ? null
                        : Center(
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ink,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.data, required this.day});
  final StudyState data;
  final DateTime day;
  @override
  Widget build(BuildContext context) {
    final done = data.completedOn(day);
    final goal = data.dailyGoal;
    final hit = done >= goal;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? const Color(0xFF204A3B) : primaryGreen,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('daily-goal'),
        onTap: () => adjustGoal(context, data),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 14, 20),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 72,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CircularProgressIndicator(
                        value: math.min(1.0, done / goal),
                        strokeCap: StrokeCap.round,
                        strokeWidth: 7,
                        color: const Color(0xFFE0F398),
                        backgroundColor: Colors.white24,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(7),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$done/$goal',
                          key: const Key('goal-count'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 21,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Today's goal",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hit
                          ? 'Goal reached!'
                          : goal - done == 1
                          ? '1 task to go'
                          : '${goal - done} tasks to go',
                      style: const TextStyle(
                        color: Color(0xFFE0F398),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.edit_outlined,
                size: 19,
                color: Colors.white,
                semanticLabel: 'Edit daily goal',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 七日图只统计勾选的计划任务。课程完成度仍按课程小节单独统计。
class ProgressReport extends StatelessWidget {
  const ProgressReport({super.key, required this.data, required this.day});
  final StudyState data;
  final DateTime day;
  static const badges = [
    ('plan', Icons.event_note_outlined, 'Planner', 'Schedule a task'),
    ('lesson', Icons.auto_stories_outlined, 'First step', 'Complete a lesson'),
    ('goal', Icons.flag_outlined, 'On target', 'Reach your daily goal'),
    ('course', Icons.school_outlined, 'Graduate', 'Finish a course'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dates = [for (int i = -6; i <= 0; i++) dayPlus(day, i)];
    final counts = dates.map(data.completedOn).toList();
    final maxCount = math.max(1, counts.reduce(math.max));
    final total = counts.fold<int>(0, (sum, n) => sum + n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: scheme.surfaceContainerLow,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last 7 days',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  total == 1 ? '1 task completed' : '$total tasks completed',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (int i = 0; i < 7; i++)
                      Expanded(
                        child: Tooltip(
                          message: shortDate(dates[i]),
                          child: Column(
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${counts[i]}',
                                  style: theme.textTheme.labelLarge,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                key: ValueKey('bar-$i'),
                                height: counts[i] == 0
                                    ? 3
                                    : 72.0 * counts[i] / maxCount,
                                width: 18,
                                decoration: BoxDecoration(
                                  color: counts[i] == 0
                                      ? scheme.outlineVariant
                                      : i == 6
                                      ? scheme.primary
                                      : scheme.tertiary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  dayNames[dates[i].weekday - 1],
                                  style: theme.textTheme.labelMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        FocusSummary(data: data),
        const SizedBox(height: 12),
        Text(
          'Achievements · ${data.awards.length}/${badges.length}',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        for (final badge in badges)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              key: ValueKey('badge-${badge.$1}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 6),
              leading: CircleAvatar(
                backgroundColor: data.awards.contains(badge.$1)
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHighest,
                child: Icon(
                  badge.$2,
                  color: data.awards.contains(badge.$1)
                      ? scheme.onPrimaryContainer
                      : scheme.outline,
                ),
              ),
              title: Text(
                badge.$3,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(badge.$4),
              trailing: data.awards.contains(badge.$1)
                  ? Icon(
                      Icons.verified_rounded,
                      color: scheme.primary,
                      semanticLabel: 'Earned',
                    )
                  : Icon(
                      Icons.lock_outline,
                      size: 20,
                      color: scheme.outline,
                      semanticLabel: 'Locked',
                    ),
            ),
          ),
      ],
    );
  }
}
