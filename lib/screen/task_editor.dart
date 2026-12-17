import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hello/models/study_models.dart';
import 'package:hello/state/study_state.dart';
import 'package:hello/widgets/common.dart';

// 学习计划使用系统时钟。仅提供应用内提醒，不申请通知权限。
Future<DateTime?> chooseDay(BuildContext context, DateTime initial) =>
    showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(math.min(initial.year, 2000)),
      lastDate: DateTime(math.max(initial.year, 2100), 12, 31),
    );

class TaskEditor extends StatefulWidget {
  const TaskEditor({
    super.key,
    required this.data,
    required this.day,
    this.original,
  });
  final StudyState data;
  final DateTime day;
  final StudyTask? original;
  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  final form = GlobalKey<FormState>();
  late String title = widget.original?.title ?? '';
  late String? courseId = widget.original?.courseId;
  late bool remind = widget.original?.remind ?? true;
  late DateTime day;
  late TimeOfDay time;
  DateTime get when =>
      DateTime(day.year, day.month, day.day, time.hour, time.minute);

  @override
  void initState() {
    super.initState();
    final date = widget.day;
    final now = DateTime.now();
    final start =
        widget.original?.when ??
        (DateUtils.isSameDay(date, now)
            ? now.add(const Duration(minutes: 30))
            : DateTime(date.year, date.month, date.day, 9));
    day = DateUtils.dateOnly(start);
    time = TimeOfDay.fromDateTime(start);
  }

  void save() {
    if (!form.currentState!.validate()) return;
    final task = StudyTask(
      id: widget.original?.id ?? makeId('task'),
      title: title.trim(),
      courseId: courseId,
      when: when,
      remind: remind,
    );
    widget.data.putTask(task);
    Navigator.pop(context, task.when);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.original != null;
    final scheme = Theme.of(context).colorScheme;
    final finished = widget.original?.complete == true;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit task' : 'Add task'),
        actions: [
          TextButton(
            key: const Key('save-task'),
            onPressed: save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: form,
        child: PageList(
          id: 'task-editor',
          children: [
            TextFormField(
              key: const Key('task-title'),
              initialValue: title,
              decoration: const InputDecoration(
                labelText: 'What will you study?',
                hintText: 'Review chapter 3',
              ),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter a task' : null,
              onChanged: (v) => title = v,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: const Key('task-course'),
              initialValue: courseId ?? '',
              decoration: const InputDecoration(labelText: 'Course (optional)'),
              isExpanded: true,
              items: [
                const DropdownMenuItem(value: '', child: Text('No course')),
                for (final c in widget.data.catalog)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(
                      c.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) =>
                  setState(() => courseId = id == '' ? null : id),
            ),
            const SizedBox(height: 16),
            Card(
              color: scheme.surfaceContainerLow,
              elevation: 0,
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    key: const Key('task-date'),
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Date'),
                    subtitle: Text(shortDate(day)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final value = await chooseDay(context, day);
                      if (value != null && mounted) setState(() => day = value);
                    },
                  ),
                  const Divider(height: 1, indent: 54, endIndent: 12),
                  ListTile(
                    key: const Key('task-time'),
                    leading: const Icon(Icons.schedule),
                    title: const Text('Time'),
                    subtitle: Text(time.format(context)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final value = await showTimePicker(
                        context: context,
                        initialTime: time,
                      );
                      if (value != null && mounted) {
                        setState(() => time = value);
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile.adaptive(
              key: const Key('remind'),
              value: remind && !finished,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              onChanged: finished ? null : (v) => setState(() => remind = v),
              title: const Text('In-app reminder'),
              subtitle: Text(
                finished ? 'Completed tasks do not send reminders.' : 'Appears on the main tabs when the app is open or when you return.',
              ),
            ),
            if (!finished && remind && !when.isAfter(DateTime.now()))
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'This time has passed. A new reminder will appear on your next visit to a main tab.',
                ),
              ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: save,
              icon: const Icon(Icons.check),
              label: Text(editing ? 'Save changes' : 'Add to schedule'),
            ),
            if (editing)
              TextButton.icon(
                key: const Key('delete-task'),
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                onPressed: () async {
                  final ok = await confirmRemoval(
                    context,
                    'Delete task?',
                    'This removes the task and its completion from your chart.',
                  );
                  if (ok && mounted) {
                    widget.data.removeTask(widget.original!);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete task'),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> adjustGoal(BuildContext context, StudyState data) async {
  int goal = data.dailyGoal;
  final value = await showDialog<int>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => AlertDialog(
        scrollable: true,
        title: const Text('Daily goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'How many planner tasks do you want to complete each day?',
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  key: const Key('goal-minus'),
                  tooltip: 'Decrease',
                  onPressed: goal <= 1 ? null : () => refresh(() => goal--),
                  icon: const Icon(Icons.remove),
                ),
                Text('$goal', style: Theme.of(ctx).textTheme.headlineMedium),
                IconButton.filledTonal(
                  key: const Key('goal-plus'),
                  tooltip: 'Increase',
                  onPressed: goal >= 20 ? null : () => refresh(() => goal++),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('goal-save'),
            onPressed: () => Navigator.pop(ctx, goal),
            child: const Text('Set goal'),
          ),
        ],
      ),
    ),
  );
  if (value != null && context.mounted) data.setGoal(value);
}
