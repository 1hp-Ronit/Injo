import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/models/mood.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:injo/data/services/image_attachment_service.dart';
import 'package:injo/features/checkin/widgets/image_viewer_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Valid 1x1 PNG.
final _tinyPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakeImageAttachmentService extends ImageAttachmentService {
  _FakeImageAttachmentService({this.galleryPath});

  String? galleryPath;
  final List<String?> deletedPaths = [];

  @override
  Future<String?> pickFromGallery() async => galleryPath;

  @override
  Future<String?> captureFromCamera() async => galleryPath;

  @override
  Future<void> deleteIfExists(String? path) async {
    deletedPaths.add(path);
    if (path == null || path.trim().isEmpty) return;
    final file = File(path);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }
}

void main() {
  testWidgets(
    'circular punch opens ImageViewerScreen while text opens Edit mode',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('injo_photo_ui_');
      final photoFile = File('${tempDir.path}/day1.png')
        ..writeAsBytesSync(_tinyPngBytes);
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final repo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

      await repo.create(
        content: 'Entry with photo',
        mood: Mood.great,
        imagePath: photoFile.path,
        createdAt: DateTime.now(),
      );
      await repo.create(
        content: 'Entry without photo',
        mood: Mood.okay,
        createdAt: DateTime.now().add(const Duration(minutes: 1)),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: const InjoApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Exactly one photo punch rendered (for the entry with imagePath).
      final punchFinder = find.bySemanticsLabel('View attached photo');
      expect(punchFinder, findsOneWidget);

      // Tapping punch opens ImageViewerScreen (NOT Edit check-in).
      await tester.tap(punchFinder);
      await tester.pumpAndSettle();
      expect(find.byType(ImageViewerScreen), findsOneWidget);
      expect(find.text('Edit check-in'), findsNothing);

      // Dismiss viewer.
      await tester.tap(find.byTooltip('Close image viewer'));
      await tester.pumpAndSettle();
      expect(find.byType(ImageViewerScreen), findsNothing);

      // Tapping text opens Edit mode.
      await tester.tap(find.text('Entry with photo'));
      await tester.pumpAndSettle();
      expect(find.text('Edit check-in'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );

  testWidgets(
    'composer attaches photo via gallery sheet, saves, removes, and cleans orphan file',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('injo_photo_comp_');
      final pickedFile = File('${tempDir.path}/picked.png')
        ..writeAsBytesSync(_tinyPngBytes);
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      final fakeImageService =
          _FakeImageAttachmentService(galleryPath: pickedFile.path);

      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final repo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            imageAttachmentServiceProvider.overrideWithValue(fakeImageService),
          ],
          child: const InjoApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Check in'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Walk in the park');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Add photo'));
      await tester.tap(find.text('Add photo'));
      await tester.pumpAndSettle();
      expect(find.text('Take photo'), findsOneWidget);
      expect(find.text('Choose from gallery'), findsOneWidget);

      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Preview attached photo'), findsOneWidget);
      expect(find.text('Replace photo'), findsOneWidget);

      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('View attached photo'), findsOneWidget);
      expect(pickedFile.existsSync(), isTrue);

      // Edit entry, remove photo, save -> file deleted & imagePath cleared.
      await tester.tap(find.text('Walk in the park'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.bySemanticsLabel('Remove photo'));
      await tester.tap(find.bySemanticsLabel('Remove photo'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Preview attached photo'), findsNothing);
      expect(find.text('Add photo'), findsOneWidget);

      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('View attached photo'), findsNothing);
      final all = await repo.getAllGroupedByDate();
      expect(all.single.entries.single.imagePath, isNull);
      expect(fakeImageService.deletedPaths, contains(pickedFile.path));
      expect(pickedFile.existsSync(), isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );
}
