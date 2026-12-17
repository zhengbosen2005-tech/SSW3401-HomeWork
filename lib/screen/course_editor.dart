import 'package:flutter/material.dart';
import 'package:hello/models/study_models.dart';
import 'package:hello/state/study_state.dart';
import 'package:hello/widgets/common.dart';

// 编辑时只改草稿。保存后才影响收藏、进度和搜索结果。
class _LessonDraft {
  _LessonDraft([Lesson? original])
    : id = original?.id ?? makeId('lesson'),
      title = original?.title ?? '',
      task = original?.task ?? '';
  final String id;
  String title;
  String task;
}

class CourseEditor extends StatefulWidget {
  const CourseEditor({super.key, required this.data, this.course});
  final StudyState data;
  final Course? course;
  @override
  State<CourseEditor> createState() => _CourseEditorState();
}

class _CourseEditorState extends State<CourseEditor> {
  final form = GlobalKey<FormState>();
  late String title = widget.course?.title ?? '';
  late String subtitle = widget.course?.subtitle ?? '';
  late final List<_LessonDraft> lessons = widget.course == null
      ? [_LessonDraft()]
      : [for (final lesson in widget.course!.lessons) _LessonDraft(lesson)];

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final old = widget.course;
    if (old != null &&
        old.lessons.any(
          (l) =>
              widget.data.checked(old, l) && !lessons.any((d) => d.id == l.id),
        )) {
      final ok = await confirmRemoval(
        context,
        'Remove completed lessons?',
        'Saving this course will delete progress on the lessons you removed.',
      );
      if (!ok || !mounted) return;
    }
    widget.data.putCourse(
      Course(
        old?.id ?? makeId('course'),
        title.trim(),
        subtitle.trim().isEmpty ? 'Personal study' : subtitle.trim(),
        old?.icon ?? Icons.menu_book_outlined,
        [for (final d in lessons) Lesson(d.id, d.title.trim(), d.task.trim())],
      ),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course == null ? 'Add course' : 'Edit course'),
        actions: [
          TextButton(
            key: const Key('save-course'),
            onPressed: save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: form,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const Key('course-title'),
                      initialValue: title,
                      decoration: const InputDecoration(
                        labelText: 'Course name',
                        hintText: 'Mobile Application Development',
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Enter a course name'
                          : null,
                      onChanged: (v) => title = v,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('course-subtitle'),
                      initialValue: subtitle,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                        hintText: 'SSW3401',
                      ),
                      textInputAction: TextInputAction.next,
                      onChanged: (v) => subtitle = v,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Lessons',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Each lesson becomes a checkbox in Course details.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    for (final row in lessons)
                      Card(
                        key: ValueKey(row.id),
                        margin: const EdgeInsets.only(top: 12),
                        elevation: 0,
                        color: theme.colorScheme.surfaceContainerLow,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 10, 14),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Lesson ${lessons.indexOf(row) + 1}',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove lesson',
                                    onPressed: lessons.length == 1
                                        ? null
                                        : () => setState(
                                            () => lessons.remove(row),
                                          ),
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                ],
                              ),
                              TextFormField(
                                key: ValueKey(
                                  'lesson-name-${lessons.indexOf(row)}',
                                ),
                                initialValue: row.title,
                                decoration: InputDecoration(
                                  labelText: 'Lesson title',
                                  hintText: 'Design a login page',
                                  fillColor: theme.colorScheme.surface,
                                ),
                                validator: (v) => (v ?? '').trim().isEmpty
                                    ? 'Enter a lesson title'
                                    : null,
                                textInputAction: TextInputAction.next,
                                onChanged: (v) => row.title = v,
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                initialValue: row.task,
                                minLines: 1,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  labelText: 'Practice notes (optional)',
                                  fillColor: theme.colorScheme.surface,
                                ),
                                onChanged: (v) => row.task = v,
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const Key('add-lesson'),
                      onPressed: () =>
                          setState(() => lessons.add(_LessonDraft())),
                      icon: const Icon(Icons.add),
                      label: const Text('Add lesson'),
                    ),
                    const SizedBox(height: 6),
                    FilledButton.icon(
                      onPressed: save,
                      icon: const Icon(Icons.check),
                      label: const Text('Save course'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
