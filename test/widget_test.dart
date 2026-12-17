import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello/app.dart';
import 'package:hello/models/study_models.dart';
import 'package:hello/services/avatar_service.dart';
import 'package:hello/services/study_store.dart';
import 'package:hello/state/study_state.dart';
import 'package:image_picker/image_picker.dart';

Finder item(String id) => find.byKey(Key(id));

Future<void> start(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const MyApp());
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('同一小节重复勾选只算一次，全部完成时为 100%', () {
    final data = StudyState();
    for (final c in courses) {
      for (final l in c.lessons) {
        data.setLesson(c, l, true);
        data.setLesson(c, l, true);
      }
    }
    expect(data.done, data.total);
    expect(data.percent, 100);
    data.setLesson(courses.first, courses.first.lessons.first, false);
    expect(data.done, data.total - 1);
  });

  testWidgets('查看全部、搜索、进入详情、更新首页进度', (t) async {
    await start(t);
    expect(find.text('佐藤ヤニコ'), findsOneWidget);
    if (find.text('View all').evaluate().isEmpty) {
      await t.drag(
        find.byKey(const PageStorageKey<String>('home')),
        const Offset(0, -360),
      );
      await t.pumpAndSettle();
    }
    await tap(t, find.text('View all'));
    await t.enterText(item('search-courses'), 'CoLor');
    await t.pumpAndSettle();
    expect(find.text('The Language of Color'), findsOneWidget);
    expect(find.text('Introduction'), findsNothing);
    await tap(t, item('courses-colour'));
    await tap(t, item('lesson-palette'));
    expect(find.text('1 of 3 lessons complete'), findsOneWidget);
    await tap(t, find.text('Done'));
    await tap(t, item('nav-home'));
    expect(find.text('1/12'), findsOneWidget);
    expect(find.text('8%'), findsOneWidget);
    if (find.text('View all').evaluate().isEmpty) {
      await t.drag(
        find.byKey(const PageStorageKey<String>('home')),
        const Offset(0, -360),
      );
      await t.pumpAndSettle();
    }
    await tap(t, find.text('View all'));
    expect(find.text('Introduction'), findsOneWidget);
    await t.enterText(item('search-courses'), 'unknown-title');
    await t.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
    await tap(t, find.text('Clear search'));
    expect(find.text('Introduction'), findsOneWidget);
  });

  testWidgets('新增收藏、从详情取消收藏、空列表返回课程', (t) async {
    await start(t);
    final data = t.widget<StudyTabs>(find.byType(StudyTabs)).data;
    await tap(t, item('nav-courses'));
    await tap(t, item('courses-heart-intro'));
    await tap(t, item('nav-saved'));
    expect(find.text('Introduction'), findsOneWidget);
    await tap(t, item('favourites-intro'));
    await tap(t, item('detail-heart'));
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('No favourites yet'), findsOneWidget);
    await tap(t, find.text('Browse courses'));
    expect(item('search-courses'), findsOneWidget);
    expect(data.savedCount, 0);
  });

  testWidgets('心情、深色模式及返回键', (t) async {
    await start(t);
    final data = t.widget<StudyTabs>(find.byType(StudyTabs)).data;
    await tap(t, item('mood-sad'));
    expect(find.text('Feeling sad'), findsOneWidget);
    await tap(t, item('theme'));
    expect(data.dark, isTrue);
    await tap(t, item('nav-settings'));
    expect(t.widget<SwitchListTile>(item('dark-switch')).value, isTrue);
    await tap(t, item('dark-switch'));
    expect(data.dark, isFalse);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Feeling sad'), findsOneWidget);
    await tap(t, item('mood-sad'));
    expect(data.mood, isNull);
  });

  testWidgets('资料为空时有提示，保存后名字会同步', (t) async {
    await start(t);
    await tap(t, find.byTooltip('Open settings'));
    await tap(t, item('edit-profile'));
    await t.enterText(item('name'), '  ');
    await tap(t, item('save-profile'));
    expect(find.text('Enter your name'), findsOneWidget);
    await t.enterText(item('name'), 'Demo Student');
    await tap(t, item('save-profile'));
    expect(find.text('Demo Student'), findsOneWidget);
    await tap(t, item('nav-home'));
    expect(find.text('Demo Student'), findsOneWidget);
  });

  testWidgets('窄屏和横屏可切换全部主页', (t) async {
    await start(t);
    for (final size in [const Size(320, 640), const Size(740, 330)]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      for (final tab in ['courses', 'planner', 'saved', 'settings', 'home']) {
        await tap(t, item('nav-$tab'));
        expect(t.takeException(), isNull);
      }
    }
  });

  testWidgets('第一次打开，收藏并勾选一节，三张卡显示实际进度', (t) async {
    await start(t);
    expect(find.text('0/12'), findsOneWidget);
    await tap(t, item('nav-courses'));
    await t.enterText(item('search-courses'), 'color');
    await t.pumpAndSettle();
    await tap(t, item('courses-heart-colour'));
    await tap(t, item('nav-saved'));
    await tap(t, item('favourites-colour'));
    await tap(t, item('lesson-palette'));
    await tap(t, find.text('Done'));
    await tap(t, item('nav-home'));
    expect(find.text('8%'), findsOneWidget);
    expect(find.text('1/12'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    await tap(t, item('theme'));
    await tap(t, find.text('Saved'));
    await tap(t, item('favourites-colour'));
    expect(find.text('1 of 3 lessons complete'), findsOneWidget);
    await tap(t, item('lesson-palette'));
    await tap(t, item('detail-heart'));
    await tap(t, find.text('Done'));
    await tap(t, item('nav-home'));
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('0/12'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });
  test('本地资料、主题、心情、收藏和完成记录可以恢复', () async {
    String? record;
    final local = StudyStore(
      read: () async => record,
      write: (s) async {
        record = s;
      },
    );
    final first = await openStudy(store: local);
    expect(first.status, LocalStatus.ready);
    first.edit(name: '  Demo  ', role: 'Student', about: 'Test', photo: null);
    first.setDark(true);
    first.selectMood(Mood.happy);
    first.setLesson(courses[0], courses[0].lessons[0], true);
    first.toggleFavourite(courses[0]);
    await first.pending;
    expect(first.status, LocalStatus.saved);
    first.dispose();
    final next = await openStudy(store: local);
    expect(next.name, 'Demo');
    expect(next.role, 'Student');
    expect(next.about, 'Test');
    expect(next.dark, isTrue);
    expect(next.mood, Mood.happy);
    expect(next.done, 1);
    expect(next.percent, 8);
    expect(next.saved(courses.first), isTrue);
    expect(next.status, LocalStatus.saved);
  });

  test('反复点爱心、切换主题和勾选时只保留最后的选择', () async {
    String? record;
    final local = StudyStore(
      read: () async => record,
      write: (s) async {
        await Future<void>.delayed(const Duration(milliseconds: 4));
        record = s;
      },
    );
    final data = await openStudy(store: local);
    data.toggleFavourite(courses.first);
    await Future<void>.delayed(const Duration(milliseconds: 1));
    for (int i = 0; i < 5; i++) {
      data.toggleFavourite(courses.first);
      data.setLesson(courses.first, courses.first.lessons.first, i.isEven);
      data.setDark(i.isOdd);
    }
    await data.pending;
    final next = await openStudy(store: local);
    expect(next.savedCount, 0);
    expect(next.done, 1);
    expect(next.dark, isFalse);
  });

  test('记录受损时临时运行，不覆盖原记录', () async {
    String record = 'invalid';
    final local = StudyStore(
      read: () async => record,
      write: (s) async {
        record = s;
      },
    );
    final data = await openStudy(store: local);
    expect(data.status, LocalStatus.temporary);
    data.setDark(true);
    await data.pending;
    expect(record, 'invalid');
  });

  test('读取失败不覆盖旧资料，写入失败可重试', () async {
    final broken = await openStudy(
      store: StudyStore(
        read: () async => throw StateError('read'),
        write: (_) async => fail('Should not overwrite'),
      ),
    );
    expect(broken.status, LocalStatus.temporary);
    bool available = false;
    String? record;
    final local = StudyStore(
      read: () async => record,
      write: (s) async {
        if (!available) throw StateError('save failed');
        record = s;
      },
    );
    final data = await openStudy(store: local);
    data.setDark(true);
    await data.pending;
    expect(data.status, LocalStatus.failed);
    available = true;
    data.retry();
    await data.pending;
    expect(data.status, LocalStatus.saved);
    expect((await openStudy(store: local)).dark, isTrue);
  });

  test('恢复时忽略已删除的课及重复进度', () async {
    final record = jsonEncode({
      'version': 1,
      'name': 'Demo',
      'role': 'Student',
      'about': '',
      'saved': ['intro', 'obsolete', 'intro'],
      'done': ['intro/goal', 'intro/goal', 'intro/obsolete'],
      'mood': 'unknown',
      'photo': '***',
    });
    final data = await openStudy(
      store: StudyStore(read: () async => record, write: (s) async {}),
    );
    expect(data.savedCount, 1);
    expect(data.done, 1);
    expect(data.mood, isNull);
    expect(data.photo, isNull);
    expect(data.status, LocalStatus.saved);
  });

  testWidgets('生成正方形缩略图，头像可以保存、恢复和重置', (t) async {
    final png = await t.runAsync(
      () => makeThumbnail(XFile('assets/images/avatar.jpg')),
    );
    expect(png, isNotNull);
    final bytes = png!;
    final header = ByteData.sublistView(bytes);
    expect(header.getUint32(16), 144);
    expect(header.getUint32(20), 144);
    expect(bytes.length, lessThanOrEqualTo(100 * 1024));
    String? record;
    final store = StudyStore(
      read: () async => record,
      write: (s) async {
        record = s;
      },
    );
    final first = await openStudy(store: store, pick: () async => bytes);
    await t.pumpWidget(MyApp(initialData: first));
    await t.pumpAndSettle();
    await tap(t, item('nav-settings'));
    expect(find.text('Auto-save is on'), findsOneWidget);
    await tap(t, item('edit-profile'));
    await tap(t, item('photo'));
    expect(item('use-original'), findsOneWidget);
    expect(first.photo, isNull);
    await tap(t, item('save-profile'));
    await first.pending;
    expect(find.text('Saved on this device'), findsOneWidget);
    final second = await openStudy(store: store);
    expect(second.photo, orderedEquals(bytes));
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MyApp(initialData: second));
    await t.pumpAndSettle();
    await tap(t, item('nav-settings'));
    await tap(t, item('edit-profile'));
    await tap(t, item('use-original'));
    await tap(t, item('save-profile'));
    await second.pending;
    expect((await openStudy(store: store)).photo, isNull);
  });

  testWidgets('取消相册和返回编辑页不会改变已保存的照片', (t) async {
    String? record;
    final store = StudyStore(
      read: () async => record,
      write: (s) async {
        record = s;
      },
    );
    final data = await openStudy(store: store, pick: () async => null);
    await t.pumpWidget(MyApp(initialData: data));
    await t.pumpAndSettle();
    await tap(t, item('nav-settings'));
    await tap(t, item('edit-profile'));
    await tap(t, item('photo'));
    expect(item('use-original'), findsNothing);
    await t.enterText(item('name'), 'Discard this');
    await t.pageBack();
    await t.pumpAndSettle();
    expect(data.name, '佐藤ヤニコ');
    expect(record, isNull);
  });

  testWidgets('Android 相册中断恢复后仍需用户点击保存', (t) async {
    final png = await t.runAsync(
      () => makeThumbnail(XFile('assets/images/avatar.jpg')),
    );
    String? record;
    final data = await openStudy(
      store: StudyStore(
        read: () async => record,
        write: (s) async {
          record = s;
        },
      ),
      recover: () async => png,
    );
    await t.pumpWidget(MyApp(initialData: data));
    await t.pumpAndSettle();
    expect(
      find.text('Photo recovered. Choose Save to keep it.'),
      findsOneWidget,
    );
    expect(record, isNull);
    await tap(t, item('save-profile'));
    await data.pending;
    expect(data.photo, orderedEquals(png!));
    expect(record, isNotNull);
  });
  test('第五版在无第四版时读第三版，此后独立保存资料、课程和计划', () async {
    final original = jsonEncode({
      'version': 1,
      'name': 'Student A',
      'role': 'Student',
      'about': 'About',
      'mood': 'happy',
      'dark': true,
      'saved': ['intro'],
      'done': ['intro/goal'],
      'photo': 'AQID',
    });
    final records = {legacyStudyKey: original};
    final store = StudyStore(
      read: () => readStudyRecord((k) async => records[k]),
      write: (v) async {
        records[studyKey] = v;
      },
    );
    final d = await openStudy(store: store);
    expect(d.name, 'Student A');
    expect(d.photo, [1, 2, 3]);
    expect(d.done, 1);
    expect(d.savedCount, 1);
    final c = courses.first;
    d.putCourse(Course(c.id, 'Edited', 'My subject', c.icon, c.lessons));
    d.setGoal(2);
    d.putTask(
      StudyTask(
        id: 'one',
        title: 'Exercise 1',
        when: DateTime(2026, 12, 17, 8),
        courseId: c.id,
        remind: true,
      ),
    );
    await d.pending;
    final again = await openStudy(store: store);
    expect(again.catalog.first.title, 'Edited');
    expect(again.count(again.catalog.first), 1);
    expect(again.saved(again.catalog.first), isTrue);
    expect(again.dailyGoal, 2);
    expect(again.tasks.single.courseId, 'intro');
    expect(again.dark, isTrue);
    expect(again.mood, Mood.happy);
    expect(again.photo, [1, 2, 3]);
    expect(records[legacyStudyKey], original);
    records[studyKey] = 'invalid';
    expect((await openStudy(store: store)).status, LocalStatus.temporary);
    expect(records[studyKey], 'invalid');
  });

  test('课程删除会清理收藏和小节，计划保留，空课程列表可以重新打开', () async {
    String? record;
    final store = StudyStore(
      read: () async => record,
      write: (v) async {
        record = v;
      },
    );
    final d = await openStudy(store: store);
    d.toggleFavourite(courses.first);
    d.setLesson(courses.first, courses.first.lessons.last, true);
    d.putTask(
      StudyTask(
        id: 'one',
        title: 'Do exercise',
        courseId: 'intro',
        when: DateTime.now(),
      ),
    );
    for (final c in courses) {
      d.removeCourse(c.id);
    }
    await d.pending;
    final loaded = await openStudy(store: store);
    expect(loaded.total, 0);
    expect(loaded.percent, 0);
    expect(loaded.done, 0);
    expect(loaded.savedCount, 0);
    expect(loaded.tasks.single.courseId, isNull);
    expect(loaded.awards, containsAll(['lesson', 'plan']));
    loaded.putCourse(courses.last);
    expect(loaded.total, 3);
  });

  test('提醒不会提前、重复或为已完成任务出现，重新安排后再次生效', () async {
    String? record;
    final store = StudyStore(
      read: () async => record,
      write: (v) async {
        record = v;
      },
    );
    final d = await openStudy(store: store);
    final start = DateTime(2026, 12, 31, 23, 55);
    final next = DateTime(2027, 1, 1, 8);
    d.putTask(StudyTask(id: 'a', title: 'A', when: start, remind: true));
    d.putTask(StudyTask(id: 'b', title: 'B', when: start, remind: true));
    d.putTask(StudyTask(id: 'c', title: 'C', when: start));
    d.checkTask(d.tasks.firstWhere((t) => t.id == 'b'), true, at: start);
    expect(
      d.takeReminders(start.subtract(const Duration(seconds: 1))),
      isEmpty,
    );
    expect(d.takeReminders(start).single.id, 'a');
    expect(d.takeReminders(start), isEmpty);
    await d.pending;
    final e = await openStudy(store: store);
    expect(e.takeReminders(next), isEmpty);
    e.putTask(StudyTask(id: 'a', title: 'A new', when: next, remind: true));
    expect(e.takeReminders(next).single.title, 'A new');
    expect(e.overdue(next).single.title, 'C');
    e.setGoal(1);
    e.checkTask(e.overdue(next).single, true, at: next);
    expect(e.completedOn(next), 1);
    expect(e.completedOn(start), 1);
    expect(e.awards, contains('goal'));
    e.checkTask(e.tasks.firstWhere((t) => t.id == 'c'), false);
    expect(e.completedOn(next), 0);
    expect(e.awards, contains('goal'));
  });

  testWidgets('添加和编辑课程、勾选、保留收藏并确认删除', (t) async {
    await start(t);
    final d = t.widget<StudyTabs>(find.byType(StudyTabs)).data;
    await tap(t, item('nav-courses'));
    await tap(t, item('add-course'));
    await tap(t, item('save-course'));
    expect(find.text('Enter a course name'), findsOneWidget);
    await t.enterText(item('course-title'), 'SSW3401');
    await t.enterText(item('lesson-name-0'), 'First lab');
    await tap(t, item('add-lesson'));
    await t.enterText(item('lesson-name-1'), 'Second lab');
    await tap(t, item('save-course'));
    final c = d.catalog.first;
    expect(c.title, 'SSW3401');
    expect(c.lessons.length, 2);
    await tap(t, item('courses-${c.id}'));
    await tap(t, item('detail-heart'));
    await tap(t, item('lesson-${c.lessons.first.id}'));
    await tap(t, item('course-options'));
    await tap(t, find.text('Edit course'));
    await t.enterText(item('course-title'), 'SSW3401 Lab');
    await t.enterText(item('lesson-name-0'), 'Profile lab');
    await tap(t, item('save-course'));
    expect(find.text('SSW3401 Lab'), findsOneWidget);
    expect(find.text('Profile lab'), findsOneWidget);
    expect(d.done, 1);
    expect(d.savedCount, 1);
    await tap(t, item('course-options'));
    await tap(t, find.text('Delete course'));
    await tap(t, find.text('Cancel'));
    expect(d.catalog.length, 5);
    await tap(t, item('course-options'));
    await tap(t, find.text('Delete course'));
    await tap(t, item('confirm-delete'));
    expect(d.catalog.length, 4);
    expect(d.done, 0);
    expect(d.savedCount, 0);
  });

  testWidgets('计划新增、关联课程、完成、切换进度图、编辑和删除', (t) async {
    await start(t);
    final d = t.widget<StudyTabs>(find.byType(StudyTabs)).data;
    await tap(t, item('nav-planner'));
    await tap(t, item('daily-goal'));
    await tap(t, item('goal-minus'));
    await tap(t, item('goal-minus'));
    await tap(t, item('goal-save'));
    expect(d.dailyGoal, 1);
    await tap(t, item('add-task'));
    await tap(t, item('save-task'));
    expect(find.text('Enter a task'), findsOneWidget);
    await t.enterText(item('task-title'), 'Read chapter 2');
    await tap(t, item('task-course'));
    await tap(t, find.text('Introduction').last);
    await tap(t, item('remind'));
    await tap(t, item('save-task'));
    final task = d.tasks.single;
    expect(task.courseId, 'intro');
    expect(task.remind, isFalse);
    await tap(t, item('check-${task.id}'));
    expect(find.text('Goal reached!'), findsOneWidget);
    await tap(t, find.text('Progress'));
    expect(find.text('1 task completed'), findsOneWidget);
    expect(d.awards, containsAll(['goal', 'plan']));
    await tap(t, find.text('Schedule'));
    await tap(t, item('task-${task.id}'));
    await t.enterText(item('task-title'), 'Updated');
    await tap(t, item('save-task'));
    expect(d.tasks.single.complete, isTrue);
    expect(d.tasks.single.title, 'Updated');
    await tap(t, item('task-${task.id}'));
    await tap(t, item('delete-task'));
    await tap(t, item('confirm-delete'));
    expect(d.tasks, isEmpty);
  });

  testWidgets('有逾期任务时进入应用会提示，点 View 定位到对应日期', (t) async {
    final d = StudyState(
      store: StudyStore(read: () async => null, write: (v) async {}),
    );
    d.putTask(
      StudyTask(
        id: 'sample',
        title: 'Review diagrams',
        when: dayPlus(DateTime.now(), -3),
        remind: true,
      ),
    );
    await t.pumpWidget(MyApp(initialData: d));
    await t.pumpAndSettle();
    expect(find.text('Study reminder · Review diagrams'), findsOneWidget);
    await tap(t, find.text('View'));
    expect(find.text('Review diagrams'), findsOneWidget);
    expect(find.text('Back to today'), findsOneWidget);
    await tap(t, item('today'));
    await t.drag(
      find.byKey(const PageStorageKey<String>('planner')),
      const Offset(0, -370),
    );
    await t.pumpAndSettle();
    expect(find.text('Earlier tasks · 1'), findsOneWidget);
    await t.pump(const Duration(seconds: 16));
    expect(find.text('Study reminder · Review diagrams'), findsNothing);
  });

  testWidgets('小屏上可以切换周、选择日期和查看进度', (t) async {
    await start(t);
    t.view.physicalSize = const Size(320, 590);
    await tap(t, item('nav-planner'));
    await tap(t, item('next-week'));
    await tap(t, item('week-3'));
    await tap(t, item('calendar'));
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tap(t, find.text('OK'));
    await t.drag(
      find.byKey(const PageStorageKey<String>('planner')),
      const Offset(0, -250),
    );
    await t.pumpAndSettle();
    await tap(t, item('today'));
    await tap(t, find.text('Progress'));
    await tap(t, item('theme'));
    expect(t.takeException(), isNull);
  });
  test('第四版存档优先导入，只写入第五版，包含自定义课程、头像及计划', () async {
    final original = jsonEncode({
      'version': 1,
      'name': 'Alice',
      'role': 'Student',
      'photo': 'AQID',
      'dark': true,
      'mood': 'happy',
      'saved': ['math'],
      'done': ['math/one'],
      'dailyGoal': 4,
      'awards': ['plan'],
      'catalog': [
        {
          'id': 'math',
          'title': 'Math',
          'subtitle': 'Lab',
          'lessons': [
            {'id': 'one', 'title': 'Exercises', 'task': 'Practice'},
          ],
        },
      ],
      'tasks': [
        {
          'id': 'p1',
          'title': 'Review the lab',
          'when': '2026-12-17T10:30:00',
          'courseId': 'math',
          'remind': true,
          'notified': false,
          'finished': null,
        },
      ],
    });
    final contents = {legacyStudyKey: 'third', previousStudyKey: original};
    final store = StudyStore(
      read: () => readStudyRecord((k) async => contents[k]),
      write: (s) async {
        contents[studyKey] = s;
      },
    );
    final data = await openStudy(store: store);
    expect(data.name, 'Alice');
    expect(data.photo, [1, 2, 3]);
    expect(data.dailyGoal, 4);
    expect(data.savedCount, 1);
    expect(data.done, 1);
    expect(data.tasks.single.courseId, 'math');
    expect(data.sessions, isEmpty);
    data.startFocus(15, taskId: 'p1');
    data.pauseFocus();
    await data.pending;
    expect(contents[previousStudyKey], original);
    expect(contents[legacyStudyKey], 'third');
    final reopened = await openStudy(store: store);
    expect(reopened.activeFocus!.title, 'Review the lab');
    expect(reopened.activeFocus!.running, isFalse);
    expect(reopened.saved(reopened.catalog.single), isTrue);
    expect(reopened.tasks.single.remind, isTrue);
    expect(reopened.dark, isTrue);
    expect(reopened.mood, Mood.happy);
  });
  test('暂停保存精确时间，跨天恢复后在截止日只入账一次', () async {
    String? record;
    var now = DateTime(2026, 12, 30, 21);
    final store = StudyStore(
      read: () async => record,
      write: (s) async {
        record = s;
      },
    );
    Future<StudyState> reopen() => openStudy(store: store, clock: () => now);
    final data = await reopen();
    data.startFocus(1);
    data.startFocus(45);
    now = now.add(const Duration(milliseconds: 10300));
    data.pauseFocus();
    expect(data.focusSeconds.value, 50);
    await data.pending;
    now = DateTime(2026, 12, 31, 23, 59, 30);
    final d = await reopen();
    expect(d.focusSeconds.value, 50);
    expect(d.activeFocus!.pausedMillis, 49700);
    d.resumeFocus();
    await d.pending;
    now = DateTime(2027, 1, 2, 10);
    final e = await reopen();
    expect(e.activeFocus, isNull);
    expect(e.sessions.single.finished, DateTime(2027, 1, 1, 0, 0, 19, 700));
    expect(e.minutesOn(DateTime(2027, 1, 1)), 1);
    expect(e.minutesOn(now), 0);
    expect(e.focusStreak, 1);
    e.syncFocus();
    e.syncFocus();
    e.saveNote(e.review!, '  Exercise 2  ');
    await e.pending;
    final f = await reopen();
    expect(f.sessions.single.note, 'Exercise 2');
    expect(f.review?.minutes, 1);
    f.closeReview();
    await f.pending;
    expect((await reopen()).review, isNull);
  });
  test('计时中停掉，不会产生记录，删除任务不会让已开始的计时失效', () {
    var now = DateTime(2027, 1, 1);
    final data = StudyState(clock: () => now);
    data.startFocus(25);
    data.discardFocus();
    expect(data.sessions, isEmpty);
    final task = StudyTask(id: 'x', title: 'Lab', when: now);
    data.putTask(task);
    data.startFocus(1, taskId: task.id);
    data.removeTask(task);
    now = now.add(const Duration(minutes: 1));
    data.pauseFocus();
    expect(data.sessions.single.title, 'Lab');
    expect(data.tasks, isEmpty);
    data.removeSession(data.sessions.single);
    expect(data.review, isNull);
    expect(data.minutesOn(now), 0);
    expect(data.focusStreak, 0);
  });
  test('跨日连续天数遇到缺口停止，按日统计多次计时', () {
    var now = DateTime(2026, 12, 11);
    final d = StudyState(clock: () => now);
    for (final day in [11, 14, 14, 15, 16]) {
      now = DateTime(2026, 12, day, now.hour + 1);
      d.startFocus(15);
      now = now.add(const Duration(minutes: 15));
      d.syncFocus();
    }
    expect(d.minutesOn(DateTime(2026, 12, 14)), 30);
    expect(d.focusStreak, 3);
    now = DateTime(2026, 12, 17);
    expect(d.focusStreak, 3);
    now = DateTime(2026, 12, 18);
    expect(d.focusStreak, 0);
  });
  testWidgets('从首页任务开始，暂停、回到首页、继续、完成、记笔记和查看统计', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    var now = DateTime.now();
    String? saved;
    final store = StudyStore(
      read: () async => saved,
      write: (v) async {
        saved = v;
      },
    );
    final data = StudyState(store: store, clock: () => now);
    final task = StudyTask(id: 'p1', title: 'Assignment', when: now);
    data.putTask(task);
    await t.pumpWidget(MyApp(initialData: data));
    await t.pumpAndSettle();
    await tap(t, item('task-action'));
    await tap(t, item('duration-1'));
    expect(find.text('01:00'), findsOneWidget);
    await tap(t, item('timer-action'));
    expect(data.activeFocus!.taskId, 'p1');
    now = now.add(const Duration(seconds: 12));
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('00:48'), findsOneWidget);
    await tap(t, item('timer-action'));
    now = now.add(const Duration(hours: 1));
    await t.pageBack();
    await t.pumpAndSettle();
    await t.drag(
      find.byKey(const PageStorageKey<String>('home')),
      const Offset(0, 480),
    );
    await t.pumpAndSettle();
    expect(find.text('00:48'), findsOneWidget);
    await tap(t, item('open-focus'));
    await tap(t, item('timer-action'));
    now = now.add(const Duration(seconds: 48));
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('Session complete'), findsOneWidget);
    expect(task.complete, isFalse);
    await tap(t, item('complete-linked-task'));
    expect(task.complete, isTrue);
    await tap(t, item('review-note'));
    await t.enterText(item('session-note'), 'My first timer');
    await tap(t, item('note-save'));
    await tap(t, item('review-done'));
    await tap(t, item('focus-history'));
    expect(find.text('My first timer'), findsOneWidget);
    expect(t.widget<Text>(item('week-focus-total')).data, '1 min');
    await data.pending;
    final again = await openStudy(store: store, clock: () => now);
    expect(again.sessions.single.note, 'My first timer');
    expect(again.tasks.single.complete, isTrue);
    expect(again.review, isNull);
  });
  testWidgets('窄屏与深色模式下可以开始、取消退出、确认退出', (t) async {
    await start(t);
    t.view.physicalSize = const Size(320, 612);
    await tap(t, item('theme'));
    await tap(t, item('open-focus'));
    await tap(t, item('duration-15'));
    await tap(t, item('timer-action'));
    await tap(t, item('timer-end'));
    await tap(t, find.text('Keep timer'));
    await tap(t, item('timer-end'));
    await tap(t, item('confirm-end'));
    expect(find.text('Start'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
