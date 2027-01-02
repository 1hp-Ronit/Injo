import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/utils/time_format.dart';
import '../repositories/check_in_repository.dart';

class MarkdownExportService {
  const MarkdownExportService();

  String serialize(
    List<CheckInDayGroup> groups, {
    required bool use24Hour,
  }) {
    final buffer = StringBuffer('# Injo Journal\n');
    for (final group in groups) {
      final date = InjoTimeFormat.parseLocalDateKey(group.localDate);
      buffer
        ..writeln()
        ..writeln('## ${InjoTimeFormat.fullDate(date)}')
        ..writeln();
      for (final entry in group.entries) {
        final time = InjoTimeFormat.formatTime(
          entry.createdAt,
          use24Hour: use24Hour,
        );
        final moodPart =
            entry.mood == null ? '' : ' *(${entry.mood!.label})*';
        final note = entry.content.replaceAll('\n', '\n  ');
        if (note.isEmpty) {
          buffer.writeln('- **$time**$moodPart —');
        } else {
          buffer.writeln('- **$time**$moodPart — $note');
        }
        for (final update in entry.taskUpdates) {
          buffer.writeln(
            '  - *Task:* ${update.taskTitle} *(${update.newStatus.label})*',
          );
        }
        final imagePath = entry.imagePath;
        if (imagePath != null && imagePath.trim().isNotEmpty) {
          final fileName = imagePath.split(RegExp(r'[/\\]')).last;
          buffer.writeln('  - *Image:* `$fileName`');
        }
      }
    }
    return buffer.toString();
  }

  /// Writes all check-ins to a temp `.md` file and launches the Android share sheet.
  /// Returns `false` if there are no check-ins to export.
  Future<bool> exportAndShare(
    CheckInRepository repo, {
    required bool use24Hour,
  }) async {
    final groups = await repo.getAllGroupedByDate();
    if (groups.isEmpty) return false;

    final markdown = serialize(groups, use24Hour: use24Hour);
    final dir = await getTemporaryDirectory();
    final todayKey = InjoTimeFormat.localDateKey(DateTime.now());
    final file = File('${dir.path}/injo-journal-$todayKey.md');
    await file.writeAsString(markdown);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/markdown')],
        subject: 'Injo Journal',
      ),
    );
    return true;
  }
}

final markdownExportServiceProvider = Provider<MarkdownExportService>((ref) {
  return const MarkdownExportService();
});
