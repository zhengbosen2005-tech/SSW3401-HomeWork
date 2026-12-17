import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:hello/models/study_models.dart';
import 'package:hello/services/avatar_service.dart';
import 'package:hello/services/study_store.dart';

// 读不出原记录时保留原文，避免用一组空资料把它覆盖。
Future<StudyState> openStudy({
  StudyStore? store,
  AvatarPicker pick = choosePhoto,
  AvatarPicker? recover,
  DateTime Function()? clock,
}) async {
  late StudyState data;
  try {
    final target = store ?? StudyStore.device();
    final previous = await target.read();
    final loaded = StudyState(store: target, pick: pick, clock: clock);
    if (previous != null) loaded._restore(previous);
    data = loaded;
  } catch (_) {
    data = StudyState(pick: pick, clock: clock);
  }

  // Android 可能在打开系统相册时回收应用。找回的图片仍需用户点 Save。
  if (recover != null ||
      (store == null &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android)) {
    try {
      data.recoveredPhoto = await (recover ?? recoverAndroidPhoto)();
    } catch (_) {
      data.pickerMessage =
          'The last photo could not be recovered. Choose it again.';
    }
  }
  data.syncFocus();
  return data;
}

// 所有页面共用同一份资料。存储和图片选择函数可以在自动化测试中替换。
class StudyState extends ChangeNotifier {
  StudyState({this.store, this.pick = choosePhoto, DateTime Function()? clock})
    : clock = clock ?? DateTime.now,
      status = store == null ? LocalStatus.temporary : LocalStatus.ready;

  final StudyStore? store;
  final AvatarPicker pick;
  LocalStatus status;
  Uint8List? photo;
  Uint8List? recoveredPhoto;
  String? pickerMessage;
  bool _disposed = false;
  int _revision = 0;
  Future<void> _pending = Future<void>.value();
  Future<void> get pending => _pending;

  // 初次运行时使用以下默认值，保存过资料后优先读取本机记录。
  String name = '佐藤ヤニコ';
  String role = 'Student';
  String about = '';
  bool dark = false;
  Mood? mood;
  final Set<String> _favourites = {};
  final Set<String> _completed = {};

  final DateTime Function() clock;
  final focusSeconds = ValueNotifier<int>(0);
  FocusRun? activeFocus;
  int lastMinutes = 25;
  final sessions = <StudySession>[];
  String? reviewId;
  StudySession? get review => reviewId == null
      ? null
      : sessions.where((s) => s.id == reviewId).firstOrNull;
  StudyTask? taskById(String? id) =>
      id == null ? null : tasks.where((t) => t.id == id).firstOrNull;
  int minutesOn(DateTime day) => sessions
      .where((s) => DateUtils.isSameDay(s.finished, day))
      .fold<int>(0, (n, s) => n + s.minutes);
  int get focusStreak {
    final days = {for (final s in sessions) DateUtils.dateOnly(s.finished)};
    var day = DateUtils.dateOnly(clock());
    if (!days.contains(day)) day = dayPlus(day, -1);
    int streak = 0;
    while (days.contains(day)) {
      streak++;
      day = dayPlus(day, -1);
    }
    return streak;
  }

  void startFocus(int minutes, {String? taskId}) {
    if (activeFocus != null) return;
    validFocusMinutes(minutes);
    final task = taskById(taskId);
    final linked = task != null && !task.complete ? task : null;
    lastMinutes = minutes;
    reviewId = null;
    activeFocus = FocusRun(
      id: makeId('focus'),
      title: linked?.title ?? 'Independent study',
      taskId: linked?.id,
      minutes: minutes,
      endMillis: clock().millisecondsSinceEpoch + minutes * 60000,
      pausedMillis: minutes * 60000,
    );
    focusSeconds.value = minutes * 60;
    _changed();
  }

  // 到点后只写入一次学习记录。实际完成日期由结束时刻决定。
  void syncFocus() {
    final run = activeFocus;
    if (run == null || _disposed) return;
    final ms = run.remaining(clock());
    if (ms > 0) {
      focusSeconds.value = (ms + 999) ~/ 1000;
      return;
    }
    final finished = DateTime.fromMillisecondsSinceEpoch(run.endMillis!);
    activeFocus = null;
    sessions.insert(
      0,
      StudySession(
        id: run.id,
        title: run.title,
        minutes: run.minutes,
        taskId: run.taskId,
        finished: finished,
      ),
    );
    reviewId = run.id;
    focusSeconds.value = 0;
    _changed();
  }

  void pauseFocus() {
    final run = activeFocus;
    if (run == null || !run.running) return;
    final ms = run.remaining(clock());
    if (ms <= 0) {
      syncFocus();
      return;
    }
    run.pausedMillis = ms;
    run.endMillis = null;
    focusSeconds.value = (ms + 999) ~/ 1000;
    _changed();
  }

  void resumeFocus() {
    final run = activeFocus;
    if (run == null || run.running) return;
    run.endMillis = clock().millisecondsSinceEpoch + run.pausedMillis;
    _changed();
  }

  void discardFocus() {
    syncFocus();
    if (activeFocus == null) return;
    activeFocus = null;
    focusSeconds.value = 0;
    _changed();
  }

  void closeReview() {
    if (reviewId == null) return;
    reviewId = null;
    _changed();
  }

  void saveNote(StudySession session, String value) {
    if (!sessions.contains(session)) return;
    session.note = value.trim();
    _changed();
  }

  void removeSession(StudySession session) {
    if (!sessions.remove(session)) return;
    if (reviewId == session.id) reviewId = null;
    _changed();
  }

  // 课程表按编号更新。删除课程时保留相关计划，只解除关联。
  final List<Course> catalog = List.of(courses);
  final List<StudyTask> tasks = [];
  int dailyGoal = 3;
  final Set<String> awards = {};

  Course? courseById(String? id) =>
      catalog.where((c) => c.id == id).firstOrNull;
  void putCourse(Course course) {
    if (course.title.trim().isEmpty ||
        course.lessons.isEmpty ||
        course.lessons.any((l) => l.title.trim().isEmpty) ||
        course.lessons.map((l) => l.id).toSet().length !=
            course.lessons.length) {
      throw ArgumentError('Invalid course');
    }
    final i = catalog.indexWhere((c) => c.id == course.id);
    if (i < 0) {
      catalog.insert(0, course);
    } else {
      catalog[i] = course;
    }
    final keys = {for (final l in course.lessons) '${course.id}/${l.id}'};
    _completed.removeWhere(
      (k) => k.startsWith('${course.id}/') && !keys.contains(k),
    );
    _changed();
  }

  void removeCourse(String id) {
    catalog.removeWhere((c) => c.id == id);
    _favourites.remove(id);
    _completed.removeWhere((key) => key.startsWith('$id/'));
    for (final t in tasks) {
      if (t.courseId == id) t.courseId = null;
    }
    _changed();
  }

  List<StudyTask> scheduled(DateTime day) =>
      tasks.where((t) => DateUtils.isSameDay(t.when, day)).toList();
  int completedOn(DateTime day) =>
      tasks.where((t) => DateUtils.isSameDay(t.finished, day)).length;
  List<StudyTask> overdue(DateTime day) => tasks
      .where((t) => !t.complete && t.when.isBefore(DateUtils.dateOnly(day)))
      .toList();

  void putTask(StudyTask task) {
    if (task.title.trim().isEmpty) throw ArgumentError('Task title required');
    final i = tasks.indexWhere((t) => t.id == task.id);
    if (i >= 0) {
      final old = tasks[i];
      task.finished = old.finished;
      task.notified =
          old.notified && task.remind && old.remind && task.when == old.when;
      tasks[i] = task;
    } else {
      tasks.add(task);
    }
    tasks.sort((a, b) => a.when.compareTo(b.when));
    _changed();
  }

  void checkTask(StudyTask task, bool value, {DateTime? at}) {
    if (!tasks.contains(task) || task.complete == value) return;
    final time = at ?? DateTime.now();
    task.finished = value ? time : null;
    if (value && completedOn(time) >= dailyGoal) awards.add('goal');
    _changed();
  }

  void removeTask(StudyTask task) {
    tasks.remove(task);
    _changed();
  }

  List<StudyTask> takeReminders(DateTime now) {
    final due = tasks
        .where(
          (t) => t.remind && !t.complete && !t.notified && !t.when.isAfter(now),
        )
        .toList();
    if (due.isNotEmpty) {
      for (final t in due) {
        t.notified = true;
      }
      _changed();
    }
    return due;
  }

  void setGoal(int goal) {
    dailyGoal = goal.clamp(1, 20);
    _changed();
  }

  // 成就解锁后保留，不随取消勾选、删除或跨日而消失。
  void _updateAwards() {
    if (done > 0) awards.add('lesson');
    if (catalog.any(
      (c) => c.lessons.isNotEmpty && count(c) == c.lessons.length,
    )) {
      awards.add('course');
    }
    if (tasks.isNotEmpty) awards.add('plan');
    if (completedOn(DateTime.now()) >= dailyGoal) awards.add('goal');
  }

  // 用真实完成数量计算统计卡。初次运行从 0 开始。
  int get savedCount => _favourites.length;
  int get total => catalog.fold<int>(0, (sum, c) => sum + c.lessons.length);
  int get done => _completed.length;
  int get percent => total == 0 ? 0 : (done * 100 / total).round();
  bool saved(Course c) => _favourites.contains(c.id);
  bool checked(Course c, Lesson l) => _completed.contains('${c.id}/${l.id}');
  int count(Course c) => c.lessons.where((l) => checked(c, l)).length;

  List<Course> search(String query, {bool onlySaved = false}) {
    final q = query.trim().toLowerCase();
    return catalog.where((c) {
      if (onlySaved && !saved(c)) return false;
      final text =
          '${c.title} ${c.subtitle} ${c.lessons.map((l) => l.title).join(' ')}';
      return text.toLowerCase().contains(q);
    }).toList();
  }

  // 课程 ID 在集合里只会出现一次。再次点击同一个爱心会取消收藏。
  void toggleFavourite(Course course) {
    if (courseById(course.id) == null) return;
    if (!_favourites.add(course.id)) _favourites.remove(course.id);
    _changed();
  }

  // 保存课程和小节的组合 ID，避免搜索或排序改变进度。
  void setLesson(Course course, Lesson lesson, bool value) {
    if (courseById(course.id)?.lessons.any((l) => l.id == lesson.id) != true) {
      return;
    }
    final key = '${course.id}/${lesson.id}';
    if (value) {
      _completed.add(key);
    } else {
      _completed.remove(key);
    }
    _changed();
  }

  void setDark(bool value) {
    dark = value;
    _changed();
  }

  void selectMood(Mood? value) {
    mood = value;
    _changed();
  }

  void edit({
    required String name,
    required String role,
    required String about,
    required Uint8List? photo,
  }) {
    this.name = name.trim();
    this.role = role.trim();
    this.about = about.trim();
    this.photo = photo;
    _changed();
  }

  // 用同一条记录保存资料和进度，避免两个页面分别改写同一个字段。
  String _encode() => jsonEncode({
    'version': 1,
    'timer': activeFocus?.toJson(),
    'sessions': [for (final session in sessions) session.toJson()],
    'reviewId': reviewId,
    'lastMinutes': lastMinutes,
    'catalog': catalog.map(encodeCourse).toList(),
    'tasks': tasks.map((task) => task.toJson()).toList(),
    'dailyGoal': dailyGoal,
    'awards': awards.toList(),
    'name': name,
    'role': role,
    'about': about,
    'photo': photo == null ? null : base64Encode(photo!),
    'dark': dark,
    'mood': mood?.name,
    'saved': _favourites.toList(),
    'done': _completed.toList(),
  });

  void _restore(String record) {
    final map = jsonDecode(record) as Map<String, dynamic>;
    if (map['version'] != 1) throw const FormatException('Unknown record.');
    name = (map['name'] as String).trim();
    role = (map['role'] as String).trim();
    if (name.isEmpty || role.isEmpty) {
      throw const FormatException('Missing profile.');
    }
    about = map['about'] as String? ?? '';
    dark = map['dark'] == true;
    mood = Mood.values.where((m) => m.name == map['mood']).firstOrNull;
    // 第三版的旧存档没有这些字段，直接沿用内置课程和空计划。
    if (map.containsKey('catalog')) {
      final list = (map['catalog'] as List)
          .cast<Map<String, dynamic>>()
          .map(decodeCourse)
          .toList();
      if (list.map((c) => c.id).toSet().length != list.length) {
        throw const FormatException('Duplicate course');
      }
      catalog
        ..clear()
        ..addAll(list);
      dailyGoal = (map['dailyGoal'] as int).clamp(1, 20);
      tasks.addAll(
        (map['tasks'] as List).cast<Map<String, dynamic>>().map(
          StudyTask.fromJson,
        ),
      );
      if (tasks.map((t) => t.id).toSet().length != tasks.length) {
        throw const FormatException('Duplicate task');
      }
      tasks.sort((a, b) => a.when.compareTo(b.when));
      for (final t in tasks) {
        if (courseById(t.courseId) == null) t.courseId = null;
      }
      awards.addAll(
        (map['awards'] as List).whereType<String>().where(
          const {'lesson', 'course', 'plan', 'goal'}.contains,
        ),
      );
    }
    if (map.containsKey('sessions')) {
      lastMinutes = validFocusMinutes(map['lastMinutes']);
      sessions.addAll(
        (map['sessions'] as List).cast<Map<String, dynamic>>().map(
          StudySession.fromJson,
        ),
      );
      final ids = sessions.map((s) => s.id).toSet();
      if (ids.length != sessions.length) {
        throw const FormatException('Duplicate focus session');
      }
      final active = map['timer'];
      if (active != null) {
        activeFocus = FocusRun.fromJson(active as Map<String, dynamic>);
        if (ids.contains(activeFocus!.id)) {
          throw const FormatException('Already counted');
        }
      } else if (ids.contains(map['reviewId'])) {
        reviewId = map['reviewId'] as String?;
      }
    }
    final validIds = catalog.map((c) => c.id).toSet();
    final validLessons = {
      for (final c in catalog)
        for (final l in c.lessons) '${c.id}/${l.id}',
    };
    _favourites.addAll(
      (map['saved'] as List).whereType<String>().where(validIds.contains),
    );
    _completed.addAll(
      (map['done'] as List).whereType<String>().where(validLessons.contains),
    );
    final encoded = map['photo'];
    if (encoded is String && encoded.isNotEmpty && encoded.length < 140000) {
      try {
        photo = base64Decode(encoded);
      } on FormatException {
        photo = null;
      }
    }
    _updateAwards();
    status = LocalStatus.saved;
  }

  // 对连续操作排队。已经有更新记录在等待时，跳过还没开始的旧写入。
  void _changed() {
    _updateAwards();
    final target = store;
    if (target == null) {
      notifyListeners();
      return;
    }
    final revision = ++_revision;
    status = LocalStatus.saving;
    _pending = _pending.then((_) async {
      if (revision != _revision) return;
      try {
        await target.write(_encode());
        if (revision == _revision) status = LocalStatus.saved;
      } catch (_) {
        if (revision == _revision) status = LocalStatus.failed;
      }
      if (!_disposed && revision == _revision) notifyListeners();
    });
    notifyListeners();
  }

  void retry() {
    if (status == LocalStatus.failed) _changed();
  }

  @override
  void dispose() {
    _disposed = true;
    focusSeconds.dispose();
    super.dispose();
  }
}
