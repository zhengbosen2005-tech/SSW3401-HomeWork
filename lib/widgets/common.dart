import 'dart:typed_data';

import 'package:flutter/material.dart';

// 共用布局和头像
// 为每个标签单独保留滚动位置，在宽屏上限制内容宽度。
class PageList extends StatelessWidget {
  const PageList({
    super.key,
    required this.id,
    required this.children,
    this.controller,
  });
  final ScrollController? controller;
  final String id;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          primary: false,
          controller: controller,
          key: PageStorageKey<String>(id),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          children: children,
        ),
      ),
    ),
  );
}

// 头像优先使用本机缩略图。无法读取时回到原来的 avatar.jpg。
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({super.key, this.photo, this.radius = 46});
  final Uint8List? photo;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget original() => Image.asset(
      'assets/images/avatar.jpg',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(
        color: scheme.primaryContainer,
        child: Icon(
          Icons.person,
          size: radius,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
    final bytes = photo;
    final picture = bytes == null
        ? original()
        : Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => original(),
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: scheme.primary, width: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: ClipOval(
          child: SizedBox.square(dimension: radius * 2, child: picture),
        ),
      ),
    );
  }
}

Future<bool> confirmRemoval(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-delete'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;
