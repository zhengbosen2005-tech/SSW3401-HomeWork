import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hello/models/study_models.dart';
import 'package:hello/state/study_state.dart';
import 'package:hello/widgets/common.dart';

void openHistory(BuildContext context, StudyState data) => Navigator.push<void>(
  context,
  MaterialPageRoute(builder: (_) => SessionHistory(data: data)),
);

class FocusSummary extends StatelessWidget {
  const FocusSummary({super.key, required this.data});
  final StudyState data;
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final minutes = data.minutesOn(data.clock());
    return InkWell(
      key: const Key('focus-history'),
      onTap: () => openHistory(context, data),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
        child: Row(
          children: [
            Icon(Icons.timelapse_rounded, color: color.primary, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '$minutes min today',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: color.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              'History',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: color.primary,
              ),
            ),
            Icon(Icons.chevron_right, color: color.primary, size: 19),
          ],
        ),
      ),
    );
  }
}

// 复盘按实际结束时间统计。删除记录不会回退已完成的计划。
Future<void> editNote(
  BuildContext context,
  StudyState data,
  StudySession entry,
) async {
  var draft = entry.note;
  final value = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Study note'),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: TextFormField(
          key: const Key('session-note'),
          autofocus: true,
          initialValue: draft,
          minLines: 3,
          maxLines: 6,
          maxLength: 280,
          onChanged: (v) => draft = v,
          decoration: const InputDecoration(hintText: 'What did you learn?'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('note-save'),
          onPressed: () => Navigator.pop(ctx, draft),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (context.mounted && value != null) data.saveNote(entry, value);
}

class SessionHistory extends StatelessWidget {
  const SessionHistory({super.key, required this.data});
  final StudyState data;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final now = data.clock();
        final week = [for (int i = -6; i <= 0; i++) dayPlus(now, i)];
        final counts = week.map(data.minutesOn).toList();
        final total = counts.fold<int>(0, (sum, v) => sum + v);
        final peak = math.max(1, counts.reduce(math.max));
        final streak = data.focusStreak;
        return Scaffold(
          appBar: AppBar(title: const Text('Focus history')),
          body: PageList(
            id: 'focus-log',
            children: [
              Container(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(22),
                ),
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last 7 days',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$total min',
                      key: const Key('week-focus-total'),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (int i = 0; i < 7; i++)
                          Expanded(
                            child: Tooltip(
                              message: shortDate(week[i]),
                              child: Column(
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${counts[i]}',
                                      style: theme.textTheme.labelMedium,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Container(
                                    height: counts[i] > 0
                                        ? math.max(5.0, 70.0 * counts[i] / peak)
                                        : 3,
                                    width: 17,
                                    decoration: BoxDecoration(
                                      color: counts[i] == 0
                                          ? colors.outlineVariant
                                          : i == 6
                                          ? colors.primary
                                          : colors.tertiary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      dayNames[week[i].weekday - 1],
                                      style: theme.textTheme.labelMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          'Today · ${counts.last} min',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          'Streak · $streak ${streak == 1 ? "day" : "days"}',
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Sessions · ${data.sessions.length}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (data.sessions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 26),
                  child: Column(
                    children: [
                      Icon(Icons.history_rounded, size: 36),
                      SizedBox(height: 12),
                      Text(
                        'Finish a timer to see your first session here.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              for (final s in data.sessions)
                Card(
                  elevation: 0,
                  color: colors.surfaceContainerLow,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 7, 4, 7),
                    key: ValueKey('session-${s.id}'),
                    onTap: () => editNote(context, data, s),
                    title: Text(
                      s.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          '${s.minutes} min  ·  ${shortDate(s.finished)}  ·  ${TimeOfDay.fromDateTime(s.finished).format(context)}',
                        ),
                        if (s.note.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              s.note,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                      ],
                    ),
                    trailing: PopupMenuButton<String>(
                      tooltip: 'Session options',
                      onSelected: (action) async {
                        if (action == 'note') {
                          await editNote(context, data, s);
                        } else if (await confirmRemoval(
                          context,
                          'Delete session?',
                          'This will remove its minutes and note. Planner tasks will stay unchanged.',
                        )) {
                          if (context.mounted) data.removeSession(s);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'note',
                          child: Text(
                            s.note.isEmpty ? 'Add a note' : 'Edit note',
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete session'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
