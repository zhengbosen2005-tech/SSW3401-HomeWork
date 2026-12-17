import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// 相册图片在 Flutter 中缩成正方形头像，去掉原图元数据和临时文件路径。
Future<Uint8List> makeThumbnail(XFile file) async {
  const edge = 144;
  final length = await file.length();
  if (length == 0 || length > 12 * 1024 * 1024) {
    throw const FormatException('The image is too large or empty.');
  }
  final bytes = await file.readAsBytes();
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.Codec? codec;
  ui.Image? source;
  ui.Picture? picture;
  ui.Image? avatar;
  try {
    codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        if (width <= 0 || height <= 0 || width * height > 60000000) {
          throw const FormatException('Invalid image dimensions.');
        }
        final scale = math.min(1.0, 640 / math.max(width, height));
        return ui.TargetImageSize(
          width: math.max(1, (width * scale).round()),
          height: math.max(1, (height * scale).round()),
        );
      },
    );
    source = (await codec.getNextFrame()).image;
    final side = math.min(source.width, source.height).toDouble();
    final from = Rect.fromCenter(
      center: Offset(source.width / 2, source.height / 2),
      width: side,
      height: side,
    );
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      source,
      from,
      Rect.fromLTWH(0, 0, edge.toDouble(), edge.toDouble()),
      Paint()..filterQuality = FilterQuality.medium,
    );
    picture = recorder.endRecording();
    avatar = await picture.toImage(edge, edge);
    final png = await avatar.toByteData(format: ui.ImageByteFormat.png);
    if (png == null || png.lengthInBytes > 100 * 1024) {
      throw const FormatException('Image cannot be stored.');
    }
    return Uint8List.sublistView(png);
  } finally {
    avatar?.dispose();
    picture?.dispose();
    source?.dispose();
    codec?.dispose();
    // instantiateImageCodecWithSize 负责释放输入缓冲区。
  }
}

Future<Uint8List?> choosePhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 640,
    maxHeight: 640,
    imageQuality: 85,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  return makeThumbnail(file);
}

Future<Uint8List?> recoverAndroidPhoto() async {
  final lost = await ImagePicker().retrieveLostData();
  if (lost.isEmpty) return null;
  final files = lost.files;
  if (files == null || files.isEmpty) {
    throw const FormatException('Could not recover the selected picture.');
  }
  return makeThumbnail(files.first);
}
