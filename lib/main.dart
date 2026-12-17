import 'package:flutter/material.dart';
import 'package:hello/app.dart';
import 'package:hello/state/study_state.dart';

// 等本机资料加载完成，再显示正确的主题、课程进度和头像。
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final data = await openStudy();
  runApp(MyApp(initialData: data));
}
