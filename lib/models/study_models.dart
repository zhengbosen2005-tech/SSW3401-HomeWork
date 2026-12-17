import 'package:flutter/material.dart';

// 示例课程和学习任务
// 每门课有固定的 id。修改标题不会丢失收藏。
// 每节课也有自己的 id、一个知识点和一项可实际操作的练习。
class Lesson {
  const Lesson(this.id, this.title, this.task);
  final String id;
  final String title;
  final String task;
}

class Course {
  const Course(this.id, this.title, this.subtitle, this.icon, this.lessons);
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Lesson> lessons;
}

const courses = [
  Course(
    'intro',
    'Introduction',
    'Start with the basics of this course.',
    Icons.school_outlined,
    [
      Lesson(
        'goal',
        'Identify a user goal',
        'Choose a student task. Describe what the student should be able to do in one sentence.',
      ),
      Lesson(
        'sketch',
        'Sketch the first screen',
        'Draw the first screen on paper. Mark the one action that starts the task.',
      ),
      Lesson(
        'check',
        'Test the first tap',
        'Ask a classmate where they would tap first. Compare their choice with your sketch.',
      ),
    ],
  ),
  Course(
    'colour',
    'The Language of Color',
    'Learn how colors communicate ideas.',
    Icons.palette_outlined,
    [
      Lesson(
        'palette',
        'Choose a palette',
        'Pick an accent for actions and a neutral background. Try the pair on a sample card.',
      ),
      Lesson(
        'contrast',
        'Check contrast',
        'Switch between light and dark mode. Check whether the smallest caption remains readable.',
      ),
      Lesson(
        'cue',
        'Add a second cue',
        'Pair a colour with a check mark or label so the selected state is also clear in grayscale.',
      ),
    ],
  ),
  Course(
    'layout',
    'Layout and Spacing',
    'Group related controls and keep labels readable.',
    Icons.dashboard_outlined,
    [
      Lesson(
        'group',
        'Group related items',
        'Place a title close to its description. Add more space before the next section.',
      ),
      Lesson(
        'align',
        'Align the edges',
        'Use the same left margin for the title, text and buttons. Check a screenshot for alignment.',
      ),
      Lesson(
        'size',
        'Try a narrow screen',
        'Open the page at 320 logical pixels wide and make sure long labels can wrap.',
      ),
    ],
  ),
  Course(
    'nav',
    'Mobile Navigation',
    'Connect pages and preserve the current tab.',
    Icons.route_outlined,
    [
      Lesson(
        'tabs',
        'Create destinations',
        'Add Home and Courses to a bottom bar. Give each destination both an icon and a label.',
      ),
      Lesson(
        'switch',
        'Connect the tabs',
        'Use the same selected index for the content and the bottom bar. Tap each tab to check both.',
      ),
      Lesson(
        'state',
        'Keep the selection',
        'Tick a lesson, switch to Home, then return to Courses. Verify the check mark is still there.',
      ),
    ],
  ),
];

// 每个心情都带文字和图标，选中状态不用单靠颜色辨认。
enum Mood {
  happy('Happy', Icons.sentiment_very_satisfied_rounded),
  sad('Sad', Icons.sentiment_dissatisfied_rounded),
  angry('Angry', Icons.sentiment_very_dissatisfied_rounded);

  const Mood(this.label, this.icon);
  final String label;
  final IconData icon;
}

// 课程允许改名。存档用固定编号关联收藏、小节进度和计划。
int _sequence = 0;
String makeId(String kind) =>
    '$kind-${DateTime.now().microsecondsSinceEpoch}-${_sequence++}';

Map<String, dynamic> encodeCourse(Course c) => {
  'id': c.id,
  'title': c.title,
  'subtitle': c.subtitle,
  'lessons': [
    for (final l in c.lessons) {'id': l.id, 'title': l.title, 'task': l.task},
  ],
};

String requiredText(Object? input) {
  if (input is! String || input.trim().isEmpty) {
    throw const FormatException('Missing text');
  }
  return input.trim();
}

Course decodeCourse(Map<String, dynamic> row) {
  final id = requiredText(row['id']);
  final icon =
      courses.where((c) => c.id == id).firstOrNull?.icon ??
      Icons.menu_book_outlined;
  final list = [
    for (final item in row['lessons'] as List)
      Lesson(
        requiredText(item['id']),
        requiredText(item['title']),
        item['task'] as String,
      ),
  ];
  if (list.isEmpty || list.map((i) => i.id).toSet().length != list.length) {
    throw const FormatException('Bad lessons');
  }
  return Course(
    id,
    requiredText(row['title']),
    row['subtitle'] as String,
    icon,
    list,
  );
}

// 计划日期与实际完成日期分开，补做昨天的任务会计入今天的目标。
class StudyTask {
  StudyTask({
    required this.id,
    required this.title,
    required this.when,
    this.courseId,
    this.remind = false,
    this.notified = false,
    this.finished,
  });
  final String id;
  final String title;
  final DateTime when;
  final bool remind;
  String? courseId;
  bool notified;
  DateTime? finished;
  bool get complete => finished != null;
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'when': when.toIso8601String(),
    'courseId': courseId,
    'remind': remind,
    'notified': notified,
    'finished': finished?.toIso8601String(),
  };
  factory StudyTask.fromJson(Map<String, dynamic> m) => StudyTask(
    id: requiredText(m['id']),
    title: requiredText(m['title']),
    when: DateTime.parse(m['when'] as String).toLocal(),
    courseId: m['courseId'] as String?,
    remind: m['remind'] == true,
    notified: m['notified'] == true,
    finished: m['finished'] == null
        ? null
        : DateTime.parse(m['finished'] as String).toLocal(),
  );
}

DateTime dayPlus(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
String shortDate(DateTime d) => '${d.day} ${monthNames[d.month - 1]} ${d.year}';

// 用结束时刻计算剩余时间，后台停留、息屏或重开不依赖 Timer 回调次数。
int validFocusMinutes(Object? raw) {
  if (raw is! int || raw < 1 || raw > 120) {
    throw const FormatException('Invalid focus duration');
  }
  return raw;
}

String asClock(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

class FocusRun {
  FocusRun({
    required this.id,
    required this.title,
    required this.taskId,
    required this.minutes,
    required this.endMillis,
    required this.pausedMillis,
  });
  final String id;
  final String title;
  final String? taskId;
  final int minutes;
  int? endMillis;
  int pausedMillis;
  bool get running => endMillis != null;
  int remaining(DateTime now) => endMillis == null
      ? pausedMillis
      : (endMillis! - now.millisecondsSinceEpoch).clamp(0, minutes * 60000);
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'task': taskId,
    'minutes': minutes,
    'end': endMillis,
    'left': pausedMillis,
  };
  factory FocusRun.fromJson(Map<String, dynamic> row) {
    final minutes = validFocusMinutes(row['minutes']);
    final paused = row['left'] as int;
    final end = row['end'] as int?;
    if (paused <= 0 || paused > minutes * 60000) {
      throw const FormatException('Invalid time');
    }
    if (end != null) DateTime.fromMillisecondsSinceEpoch(end);
    return FocusRun(
      id: requiredText(row['id']),
      title: requiredText(row['title']),
      taskId: row['task'] as String?,
      minutes: minutes,
      endMillis: end,
      pausedMillis: paused,
    );
  }
}

class StudySession {
  StudySession({
    required this.id,
    required this.title,
    required this.minutes,
    required this.taskId,
    required this.finished,
    this.note = '',
  });
  final String id;
  final String title;
  final int minutes;
  final String? taskId;
  final DateTime finished;
  String note;
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'minutes': minutes,
    'task': taskId,
    'finished': finished.toIso8601String(),
    'note': note,
  };
  factory StudySession.fromJson(Map<String, dynamic> m) => StudySession(
    id: requiredText(m['id']),
    title: requiredText(m['title']),
    minutes: validFocusMinutes(m['minutes']),
    taskId: m['task'] as String?,
    finished: DateTime.parse(m['finished'] as String).toLocal(),
    note: m['note'] as String? ?? '',
  );
}
