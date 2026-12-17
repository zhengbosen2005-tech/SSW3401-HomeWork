import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:hello/models/study_models.dart';
import 'package:hello/screen/focus_history.dart';
import 'package:hello/services/study_store.dart';
import 'package:hello/state/study_state.dart';
import 'package:hello/widgets/common.dart';

void openTimer(BuildContext context, StudyState data, {String? taskId}) {
  data.syncFocus();
  Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => FocusPage(data: data, taskId: taskId),
    ),
  );
}

// 选择时长和任务。返回首页不会结束会话，手动结束需要确认。
class FocusPage extends StatefulWidget {
  const FocusPage({super.key, required this.data, this.taskId});
  final StudyState data;
  final String? taskId;
  @override
  State<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<FocusPage> {
  late int minutes = widget.data.lastMinutes;
  late String? selected = widget.taskId ?? widget.data.activeFocus?.taskId;
  Future<void> end() async {
    final d = widget.data;
    final id = d.activeFocus?.id;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End this session?'),
        scrollable: true,
        content: const Text(
          'This unfinished session will be discarded. Your planner task will stay as it is.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep timer'),
          ),
          FilledButton(
            key: const Key('confirm-end'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('End session'),
          ),
        ],
      ),
    );
    if (yes == true && mounted && id == d.activeFocus?.id) d.discardFocus();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final run = data.activeFocus;
        final review = data.review;
        final choices = data.tasks.where((t) => !t.complete).toList();
        final taskId = choices.any((t) => t.id == selected) ? selected : null;
        final task = data.taskById(run?.taskId);
        final maxSeconds = (run?.minutes ?? minutes) * 60;
        final state = run == null
            ? 'Ready'
            : run.running
            ? 'Focusing'
            : 'Paused';
        return Scaffold(
          appBar: AppBar(
            title: const Text('Focus timer'),
            actions: [
              IconButton(
                key: const Key('timer-history'),
                tooltip: 'Focus history',
                icon: const Icon(Icons.history_rounded),
                onPressed: () => openHistory(context, data),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: review != null
              ? _ReviewPanel(
                  data: data,
                  entry: review,
                  again: () {
                    setState(() => selected = review.taskId);
                    data.closeReview();
                  },
                )
              : PageList(
                  id: 'focus-timer',
                  children: [
                    const SizedBox(height: 12),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 260),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Padding(
                            padding: const EdgeInsets.all(9),
                            child: ValueListenableBuilder<int>(
                              valueListenable: data.focusSeconds,
                              builder: (context, remaining, _) {
                                final seconds = run != null
                                    ? remaining
                                    : maxSeconds;
                                return Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned.fill(
                                      child: CircularProgressIndicator(
                                        strokeCap: StrokeCap.round,
                                        strokeWidth: 10,
                                        value: seconds / maxSeconds,
                                        color: colors.primary,
                                        backgroundColor:
                                            colors.surfaceContainerHighest,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: DecoratedBox(
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: FractionallySizedBox(
                                            widthFactor: 0.83,
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    run?.running == true
                                                        ? Icons.timer_outlined
                                                        : Icons.spa_outlined,
                                                    color: colors.primary,
                                                    size: 25,
                                                  ),
                                                  const SizedBox(height: 5),
                                                  Text(
                                                    asClock(seconds),
                                                    key: const Key(
                                                      'timer-display',
                                                    ),
                                                    style: TextStyle(
                                                      color: colors.onSurface,
                                                      fontSize: 57,
                                                      letterSpacing: -2,
                                                      height: 1.15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontFeatures: const [
                                                        ui.FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(height: 7),
                                                  Text(
                                                    state,
                                                    style: TextStyle(
                                                      color: colors.primary,
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (run == null) ...[
                      Center(
                        child: Wrap(
                          spacing: 7,
                          runSpacing: 4,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final m in [1, 15, 25, 45])
                              ChoiceChip(
                                key: ValueKey('duration-$m'),
                                showCheckmark: false,
                                selected: minutes == m,
                                label: Text('$m min'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 7,
                                ),
                                onSelected: (_) => setState(() => minutes = m),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        key: const Key('focus-task'),
                        initialValue: taskId ?? '',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Task (optional)',
                          prefixIcon: Icon(Icons.event_note_rounded),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Independent study'),
                          ),
                          for (final t in choices)
                            DropdownMenuItem(
                              value: t.id,
                              child: Text(
                                '${t.title}  ·  ${shortDate(t.when)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) =>
                            setState(() => selected = v == '' ? null : v),
                      ),
                    ] else ...[
                      Text(
                        task?.title ?? run.title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${run.minutes} min session',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: const Key('timer-action'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 54),
                      ),
                      onPressed: run == null
                          ? () => data.startFocus(minutes, taskId: taskId)
                          : run.running
                          ? data.pauseFocus
                          : data.resumeFocus,
                      icon: Icon(
                        run?.running == true
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        run == null
                            ? 'Start'
                            : run.running
                            ? 'Pause'
                            : 'Resume',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (run != null)
                      TextButton(
                        key: const Key('timer-end'),
                        onPressed: end,
                        child: const Text('End session'),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      run == null
                          ? 'Try 1 min for a quick test. Completed sessions appear in History.'
                          : run.running
                          ? 'You can leave this screen. Check back in the app when time is up.'
                          : 'Your remaining time is saved until you resume.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _ReviewPanel extends StatelessWidget {
  const _ReviewPanel({
    required this.data,
    required this.entry,
    required this.again,
  });
  final StudyState data;
  final StudySession entry;
  final VoidCallback again;
  @override
  Widget build(BuildContext context) {
    final task = data.taskById(entry.taskId);
    final theme = Theme.of(context);
    return PageList(
      id: 'review',
      children: [
        const SizedBox(height: 22),
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              Icons.done_all_rounded,
              size: 46,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Session complete',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${entry.minutes} min  ·  ${entry.title}',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          data.status == LocalStatus.failed
              ? 'Save failed. Retry in Settings.'
              : data.status == LocalStatus.temporary
              ? 'Session only. Open Settings for details.'
              : data.status == LocalStatus.saving
              ? 'Saving…'
              : 'Saved to your focus history.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 22),
        if (task != null)
          CheckboxListTile(
            key: const Key('complete-linked-task'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            title: const Text('Mark task complete'),
            subtitle: Text(task.title),
            value: task.complete,
            onChanged: (v) => data.checkTask(task, v == true),
          ),
        if (entry.note.isNotEmpty)
          Padding(padding: const EdgeInsets.all(10), child: Text(entry.note)),
        OutlinedButton.icon(
          key: const Key('review-note'),
          onPressed: () => editNote(context, data, entry),
          icon: const Icon(Icons.edit_note),
          label: Text(entry.note.isEmpty ? 'Add a note' : 'Edit note'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('review-done'),
          onPressed: () {
            data.closeReview();
            Navigator.pop(context);
          },
          child: const Text('Done'),
        ),
        TextButton(onPressed: again, child: const Text('Set another timer')),
      ],
    );
  }
}
