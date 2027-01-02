import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/data/services/image_attachment_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(ImageAttachmentService.channelName);
  final service = ImageAttachmentService();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('pickFromGallery returns saved path or null on cancel', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'pickImageFromGallery');
      return '/data/user/0/com.injo.app/files/checkin_images/g1.jpg';
    });
    expect(
      await service.pickFromGallery(),
      '/data/user/0/com.injo.app/files/checkin_images/g1.jpg',
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
    expect(await service.pickFromGallery(), isNull);
  });

  test('captureFromCamera returns saved path or null on cancel', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'captureImageFromCamera');
      return '/data/user/0/com.injo.app/files/checkin_images/c1.jpg';
    });
    expect(
      await service.captureFromCamera(),
      '/data/user/0/com.injo.app/files/checkin_images/c1.jpg',
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => '   ');
    expect(await service.captureFromCamera(), isNull);
  });

  test('deleteIfExists removes existing file and safely ignores missing/null', () async {
    final tempDir = await Directory.systemTemp.createTemp('injo_img_test_');
    addTearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    final file = File('${tempDir.path}/sample.jpg');
    await file.writeAsBytes([1, 2, 3]);
    expect(await file.exists(), isTrue);

    await service.deleteIfExists(file.path);
    expect(await file.exists(), isFalse);

    // Calling again on missing file, null, or blank path must not throw.
    await service.deleteIfExists(file.path);
    await service.deleteIfExists(null);
    await service.deleteIfExists('   ');
  });
}
