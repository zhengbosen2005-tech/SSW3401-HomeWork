import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:hello/services/study_store.dart';
import 'package:hello/state/study_state.dart';
import 'package:hello/widgets/common.dart';

// 设置与资料编辑
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.data});
  final StudyState data;

  @override
  Widget build(BuildContext context) {
    return PageList(
      id: 'settings',
      children: [
        // 原工程中 Name 对应的 Text 为空，改成读取首页共用的 data.name。
        Card(
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                StudentAvatar(photo: data.photo, radius: 38),
                const SizedBox(height: 10),
                Text(
                  data.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(data.role, textAlign: TextAlign.center),
                if (data.about.isNotEmpty)
                  Text(data.about, textAlign: TextAlign.center),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const Key('edit-profile'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => EditProfile(data: data),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 19),
                  label: const Text('Edit profile'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          key: const Key('dark-switch'),
          title: const Text('Dark mode'),
          value: data.dark,
          secondary: const Icon(Icons.dark_mode_outlined),
          onChanged: data.setDark,
        ),
        const SizedBox(height: 10),
        StoragePanel(data: data),
      ],
    );
  }
}

// 真正写入后才显示 Saved；如果出错，保留页面数据并提供重试。
class StoragePanel extends StatelessWidget {
  const StoragePanel({super.key, required this.data});
  final StudyState data;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final warning =
        data.status == LocalStatus.failed ||
        data.status == LocalStatus.temporary;
    final (icon, title, detail) = switch (data.status) {
      LocalStatus.ready => (
        Icons.phone_android_outlined,
        'Auto-save is on',
        'Changes will be saved on this device.',
      ),
      LocalStatus.saving => (
        Icons.sync_rounded,
        'Saving changes…',
        'Please wait before closing the app.',
      ),
      LocalStatus.saved => (
        Icons.check_circle_outline,
        'Saved on this device',
        'Your profile, courses, planner and focus sessions are saved here.',
      ),
      LocalStatus.failed => (
        Icons.error_outline,
        'Could not save',
        'Check your storage, then try again.',
      ),
      LocalStatus.temporary => (
        Icons.warning_amber_rounded,
        'Temporary session',
        'Local data could not be loaded. Restart the app before editing.',
      ),
    };
    return Card(
      elevation: 0,
      color: warning ? colors.errorContainer : colors.secondaryContainer,
      child: ListTile(
        key: const Key('storage-status'),
        leading: Icon(
          icon,
          color: warning
              ? colors.onErrorContainer
              : colors.onSecondaryContainer,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(detail),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        trailing: data.status == LocalStatus.failed
            ? TextButton(onPressed: data.retry, child: const Text('Retry'))
            : null,
      ),
    );
  }
}

class EditProfile extends StatefulWidget {
  const EditProfile({super.key, required this.data, this.recoveredPhoto});
  final Uint8List? recoveredPhoto;
  final StudyState data;
  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name, role, about;
  Uint8List? photo;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.data.name);
    role = TextEditingController(text: widget.data.role);
    about = TextEditingController(text: widget.data.about);
    photo = widget.recoveredPhoto ?? widget.data.photo;
  }

  @override
  void dispose() {
    name.dispose();
    role.dispose();
    about.dispose();
    super.dispose();
  }

  // 选择、取消和恢复默认头像都只改变这次预览，点 Save 才生效。
  Future<void> choose() async {
    if (busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => busy = true);
    try {
      final selection = await widget.data.pick();
      if (mounted && selection != null) setState(() => photo = selection);
    } on FormatException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choose a smaller JPG or PNG photo.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this image. Try another photo.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // 校验通过后同时更新设置页和首页。按返回键会放弃尚未保存的修改。
  void save() {
    if (busy || !form.currentState!.validate()) return;
    widget.data.edit(
      name: name.text,
      role: role.text,
      about: about.text,
      photo: photo,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: [
          TextButton(
            key: const Key('save-profile'),
            onPressed: busy ? null : save,
            child: const Text('Save'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: form,
        child: PageList(
          id: 'edit',
          children: [
            Center(child: StudentAvatar(photo: photo)),
            const SizedBox(height: 12),
            if (widget.recoveredPhoto != null)
              const Text(
                'Photo recovered. Choose Save to keep it.',
                textAlign: TextAlign.center,
              ),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const Key('photo'),
                  onPressed: busy ? null : choose,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(busy ? 'Opening…' : 'Choose photo'),
                ),
                if (photo != null)
                  TextButton(
                    key: const Key('use-original'),
                    onPressed: busy ? null : () => setState(() => photo = null),
                    child: const Text('Use original'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('name'),
              controller: name,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter your name' : null,
            ),
            const SizedBox(height: 18),
            TextFormField(
              key: const Key('role'),
              controller: role,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Role',
                prefixIcon: Icon(Icons.school_outlined),
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter your role' : null,
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: about,
              minLines: 2,
              maxLines: 4,
              maxLength: 160,
              decoration: const InputDecoration(
                labelText: 'About me',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: busy ? null : save,
              icon: const Icon(Icons.check),
              label: const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
