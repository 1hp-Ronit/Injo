import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ImageAttachmentService {
  ImageAttachmentService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.injo.app/media_picker';
  final MethodChannel _channel;

  Future<String?> pickFromGallery() async {
    final path = await _channel.invokeMethod<String>('pickImageFromGallery');
    if (path == null || path.trim().isEmpty) return null;
    return path;
  }

  Future<String?> captureFromCamera() async {
    final path = await _channel.invokeMethod<String>('captureImageFromCamera');
    if (path == null || path.trim().isEmpty) return null;
    return path;
  }

  Future<void> deleteIfExists(String? path) async {
    if (path == null || path.trim().isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore deletion errors for missing or already-removed files.
    }
  }
}

final imageAttachmentServiceProvider = Provider<ImageAttachmentService>(
  (ref) => ImageAttachmentService(),
);
