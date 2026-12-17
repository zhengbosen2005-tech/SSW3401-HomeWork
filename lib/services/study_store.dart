import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

// 本机保存。仅用于这份应用的学习记录，不存密码和账号凭据。
const legacyStudyKey = 'hello.ssw3401.profile.stage3.v1';
const previousStudyKey = 'hello.ssw3401.profile.stage4.v1';
const studyKey = 'hello.ssw3401.profile.stage5.v1';

Future<String?> readStudyRecord(
  Future<String?> Function(String key) read,
) async {
  return await read(studyKey) ??
      await read(previousStudyKey) ??
      await read(legacyStudyKey);
}

typedef AvatarPicker = Future<Uint8List?> Function();

class StudyStore {
  const StudyStore({required this.read, required this.write});
  final Future<String?> Function() read;
  final Future<void> Function(String) write;

  factory StudyStore.device() {
    final preferences = SharedPreferencesAsync();
    return StudyStore(
      read: () => readStudyRecord(preferences.getString),
      write: (value) => preferences.setString(studyKey, value),
    );
  }
}

enum LocalStatus { ready, saving, saved, failed, temporary }
