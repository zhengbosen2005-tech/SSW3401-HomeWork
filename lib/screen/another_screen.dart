import 'package:flutter/material.dart';
import 'package:hello/models/study_models.dart';
import 'package:hello/screen/course_editor.dart';
import 'package:hello/state/study_state.dart';
import 'package:hello/widgets/common.dart';

// 课程、搜索、收藏和小节详情
// 底栏的 Courses 和 Favourites 共用课程列表。第二页有搜索、进度和详情。
class AnotherScreen extends StatefulWidget {
  const AnotherScreen({
    super.key,
    required this.data,
    this.onlySaved = false,
    this.onBrowse,
  });
  final StudyState data;
  final bool onlySaved;
  final VoidCallback? onBrowse;
  @override
  State<AnotherScreen> createState() => _AnotherScreenState();
}

class _AnotherScreenState extends State<AnotherScreen> {
  final _controller = TextEditingController();
  // 普通切换保留列表位置。点 View all 或 Browse courses 重新打开时从顶部开始。
  final _scroll = ScrollController(keepScrollOffset: false);
  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _addCourse() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CourseEditor(data: widget.data)),
    );
    if (!mounted || saved != true) return;
    _clear();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _clear() {
    _controller.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final onlySaved = widget.onlySaved;
    final matches = data.search(_controller.text, onlySaved: onlySaved);
    final emptyShelf = onlySaved && data.savedCount == 0;
    final scheme = Theme.of(context).colorScheme;
    final section = onlySaved ? 'favourites' : 'courses';
    return PageList(
      id: section,
      controller: _scroll,
      children: [
        if (!emptyShelf) ...[
          TextField(
            key: ValueKey('search-$section'),
            controller: _controller,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: onlySaved
                  ? 'Search favourites'
                  : 'Search courses or lessons',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: _clear,
                      icon: const Icon(Icons.close),
                    ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 6,
            spacing: 4,
            children: [
              Text(
                '${matches.length} ${matches.length == 1 ? "course" : "courses"}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
              if (!onlySaved)
                FilledButton.icon(
                  key: const Key('add-course'),
                  onPressed: _addCourse,
                  icon: const Icon(Icons.add, size: 19),
                  label: const Text('Add course'),
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        if (matches.isEmpty && (onlySaved || data.catalog.isNotEmpty))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 12),
            child: Column(
              children: [
                Icon(
                  emptyShelf ? Icons.favorite_outline : Icons.search_off,
                  size: 46,
                  color: scheme.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  emptyShelf ? 'No favourites yet' : 'No matches',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  emptyShelf
                      ? 'Tap a heart to save a course here.'
                      : 'Try a different course or lesson title.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: emptyShelf ? widget.onBrowse : _clear,
                  child: Text(emptyShelf ? 'Browse courses' : 'Clear search'),
                ),
              ],
            ),
          ),
        if (!onlySaved && data.catalog.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Add a course to start tracking lessons.',
              textAlign: TextAlign.center,
            ),
          ),
        for (final course in matches)
          CourseTile(data: data, course: course, source: section),
      ],
    );
  }
}

class FavouriteButton extends StatelessWidget {
  const FavouriteButton({super.key, required this.data, required this.course});
  final StudyState data;
  final Course course;
  @override
  Widget build(BuildContext context) {
    final saved = data.saved(course);
    return IconButton(
      tooltip: saved ? 'Remove from favourites' : 'Add to favourites',
      onPressed: () => data.toggleFavourite(course),
      icon: Icon(
        saved ? Icons.favorite_rounded : Icons.favorite_outline,
        color: saved
            ? const Color(0xFFDE526F)
            : Theme.of(context).colorScheme.outline,
      ),
    );
  }
}

// 无论从哪一页打开同一门课，读和写的都是同一个 course.id。
class CourseTile extends StatelessWidget {
  const CourseTile({
    super.key,
    required this.course,
    required this.data,
    required this.source,
  });
  final Course course;
  final StudyState data;
  final String source;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = data.count(course);
    final total = course.lessons.length;
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        key: ValueKey('$source-${course.id}'),
        onTap: () {
          FocusScope.of(context).unfocus();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CourseDetails(data: data, course: course),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 15, 4, 15),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Icon(
                    done == total ? Icons.task_alt : course.icon,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      course.subtitle,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: LinearProgressIndicator(
                            value: total == 0 ? 0 : done / total,
                            borderRadius: BorderRadius.circular(4),
                            minHeight: 5,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$done/$total',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              FavouriteButton(
                key: ValueKey('$source-heart-${course.id}'),
                data: data,
                course: course,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CourseDetails extends StatelessWidget {
  const CourseDetails({super.key, required this.course, required this.data});
  final Course course;
  final StudyState data;

  @override
  Widget build(BuildContext context) {
    // push 出来的详情是独立路由，需要自己监听勾选和收藏的更新。
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final course = data.courseById(this.course.id) ?? this.course;
        final done = data.count(course);
        final total = course.lessons.length;
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Course details'),
            actions: [
              FavouriteButton(
                key: const Key('detail-heart'),
                data: data,
                course: course,
              ),
              PopupMenuButton<String>(
                tooltip: 'Course options',
                key: const Key('course-options'),
                onSelected: (action) async {
                  if (action == 'edit') {
                    await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CourseEditor(data: data, course: course),
                      ),
                    );
                  } else if (await confirmRemoval(
                    context,
                    'Delete course?',
                    '“${course.title}” and its lesson progress will be removed. Scheduled tasks will stay in Planner.',
                  )) {
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    data.removeCourse(course.id);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit course')),
                  PopupMenuItem(value: 'delete', child: Text('Delete course')),
                ],
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: PageList(
            id: 'detail-${course.id}',
            children: [
              Text(
                course.title,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(course.subtitle),
              const SizedBox(height: 22),
              Text(
                done == total
                    ? 'Course complete'
                    : '$done of $total lessons complete',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: total == 0 ? 0 : done / total,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 20),
              for (final lesson in course.lessons)
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: CheckboxListTile(
                    key: ValueKey('lesson-${lesson.id}'),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: const EdgeInsets.fromLTRB(5, 8, 12, 8),
                    title: Text(
                      lesson.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: lesson.task.isEmpty
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(lesson.task),
                          ),
                    value: data.checked(course, lesson),
                    onChanged: (value) =>
                        data.setLesson(course, lesson, value == true),
                  ),
                ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Done'),
              ),
            ],
          ),
        );
      },
    );
  }
}
