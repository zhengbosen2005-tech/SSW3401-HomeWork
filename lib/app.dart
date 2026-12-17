import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hello/screen/another_screen.dart';
import 'package:hello/screen/home.dart';
import 'package:hello/screen/planner.dart';
import 'package:hello/screen/settings.dart';
import 'package:hello/services/study_store.dart';
import 'package:hello/state/study_state.dart';
import 'package:hello/theme/app_theme.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.initialData});
  final StudyState? initialData;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // 只创建一次，复用这个对象。测试可以直接传入一个临时存储。
  late final StudyState data = widget.initialData ?? StudyState();

  @override
  void dispose() {
    data.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 修改资料、切换主题、收藏、勾选等会触发 notifyListeners，相关页面一起刷新。
    return ListenableBuilder(
      listenable: data,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Student Profile',
        theme: studyTheme(Brightness.light),
        darkTheme: studyTheme(Brightness.dark),
        themeMode: data.dark ? ThemeMode.dark : ThemeMode.light,
        home: StudyTabs(data: data),
      ),
    );
  }
}

// 底栏与页面切换
class StudyTabs extends StatefulWidget {
  const StudyTabs({super.key, required this.data});
  final StudyState data;
  @override
  State<StudyTabs> createState() => _StudyTabsState();
}

class _StudyTabsState extends State<StudyTabs> with WidgetsBindingObserver {
  // 0 首页，1 课程，2 计划，3 收藏，4 设置。下标与下面 children 和 items 的顺序一致。
  int _index = 0;
  int _allCoursesRequest = 0;
  static const _titles = [
    'Student Profile',
    'Courses',
    'Planner',
    'Favourites',
    'Settings',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 只刷新秒数。计时开始、暂停、继续和结束才需要写入磁盘。
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (widget.data.activeFocus?.running == true) widget.data.syncFocus();
      if (timer.tick % 15 == 0) _tick();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final data = widget.data;
      _tick();
      final photo = data.recoveredPhoto;
      data.recoveredPhoto = null;
      if (photo != null) {
        Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (_) => EditProfile(data: data, recoveredPhoto: photo),
          ),
        );
      } else if (data.pickerMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data.pickerMessage!)),
        );
      }
    });
  }

  final _planner = GlobalKey<PlannerPageState>();
  late final Timer _timer;
  DateTime _lastDay = DateTime.now();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tick());
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }

  // 只在前台提醒一次。暂停或退出期间错过的任务，下次打开时一起提示。
  void _tick() {
    if (!mounted) return;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    widget.data.syncFocus();
    final now = DateTime.now();
    if (!DateUtils.isSameDay(_lastDay, now)) {
      _planner.currentState?.changeDay(_lastDay, now);
      setState(() => _lastDay = now);
    }
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final due = widget.data.takeReminders(now);
    if (due.isEmpty) return;
    final msg = due.length == 1
        ? 'Study reminder · ${due.first.title}'
        : '${due.length} study tasks are due';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        content: Text(msg, maxLines: 3, overflow: TextOverflow.ellipsis),
        action: SnackBarAction(
          label: 'View',
          onPressed: () {
            if (!mounted) return;
            _select(2);
            _planner.currentState?.jumpTo(due.first.when);
          },
        ),
      ),
    );
  }

  void _select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _index = index);
  }

  void _viewAll() {
    // “查看全部”要清空旧的搜索条件。直接切换底栏则保留上次的搜索。
    setState(() {
      _allCoursesRequest++;
      _index = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return PopScope<Object?>(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _index != 0) _select(0);
      },
      child: Scaffold(
        appBar: _index == 0
            ? AppBar(
                toolbarHeight: 76,
                titleSpacing: 18,
                centerTitle: false,
                title: ProfileHeading(data: data),
                actions: [
                  IconButton(
                    key: const Key('theme'),
                    tooltip: data.dark ? 'Use light mode' : 'Use dark mode',
                    onPressed: () => data.setDark(!data.dark),
                    icon: Icon(
                      data.dark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Open settings',
                    onPressed: () => _select(4),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                  const SizedBox(width: 6),
                ],
              )
            : AppBar(
                leading: IconButton(
                  key: const Key('theme'),
                  tooltip: data.dark ? 'Use light mode' : 'Use dark mode',
                  icon: Icon(
                    data.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                  onPressed: () => data.setDark(!data.dark),
                ),
                title: Text(
                  _titles[_index],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                actions: [
                  if (_index != 4)
                    IconButton(
                      tooltip: 'Open settings',
                      icon: const Icon(Icons.settings_outlined),
                      onPressed: () => _select(4),
                    )
                  else
                    IconButton(
                      tooltip: 'Home',
                      icon: const Icon(Icons.home_outlined),
                      onPressed: () => _select(0),
                    ),
                  const SizedBox(width: 4),
                ],
              ),
        body: Column(
          children: [
            if (_index != 4 &&
                (data.status == LocalStatus.failed ||
                    data.status == LocalStatus.temporary))
              Material(
                color: Theme.of(context).colorScheme.errorContainer,
                child: InkWell(
                  onTap: () => _select(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            data.status == LocalStatus.failed
                                ? 'Could not save. Open Settings to retry.'
                                : 'Temporary session. Open Settings for details.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: [
                  ProfilePage(
                    data: data,
                    onCourses: _viewAll,
                    onSaved: () => _select(3),
                    onPlanner: () {
                      _select(2);
                      _planner.currentState?.jumpTo(DateTime.now());
                    },
                  ),
                  AnotherScreen(key: ValueKey(_allCoursesRequest), data: data),
                  PlannerPage(key: _planner, data: data),
                  AnotherScreen(
                    data: data,
                    onlySaved: true,
                    onBrowse: _viewAll,
                  ),
                  SettingsPage(data: data),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          currentIndex: _index,
          onTap: _select,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined, key: Key('nav-home')),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined, key: Key('nav-courses')),
              activeIcon: Icon(Icons.menu_book_rounded),
              label: 'Courses',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.calendar_month_outlined,
                key: Key('nav-planner'),
              ),
              activeIcon: Icon(Icons.calendar_month),
              label: 'Planner',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border, key: Key('nav-saved')),
              activeIcon: Icon(Icons.favorite),
              label: 'Favourites',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined, key: Key('nav-settings')),
              activeIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
