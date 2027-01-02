import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/utils/time_format.dart';
import '../models/mood.dart';
import '../repositories/check_in_repository.dart';

class ParsedImportEntry {
  const ParsedImportEntry({
    required this.content,
    required this.mood,
    required this.createdAt,
    required this.localDate,
  });

  final String content;
  final Mood? mood;
  final DateTime createdAt;
  final String localDate;
}

class ImportResult {
  const ImportResult({
    required this.imported,
    required this.skipped,
  });

  final int imported;
  final int skipped;
}

class MarkdownImportService {
  const MarkdownImportService();

  static const MethodChannel _channel = MethodChannel('com.injo.app/file_picker');

  static final DateFormat _fullDateFormat = DateFormat('EEEE, d MMMM yyyy');
  static final DateFormat _isoDateFormat = DateFormat('yyyy-MM-dd');
  static final RegExp _entryRegex = RegExp(
    r'^-\s+\*\*(.+?)\*\*(?:\s+\*\((.+?)\)\*)?\s+[—–-]\s+(.*)$',
  );
  static final RegExp _metadataLineRegex = RegExp(
    r'^-\s+\*(?:Task|Image):\*',
  );

  List<ParsedImportEntry> parse(String markdown) {
    final lines = markdown.replaceAll('\r\n', '\n').split('\n');
    final parsed = <ParsedImportEntry>[];

    DateTime? currentDate;
    String? pendingTimeText;
    Mood? pendingMood;
    final pendingContent = StringBuffer();

    void flushPending() {
      final date = currentDate;
      final timeText = pendingTimeText;
      if (date == null || timeText == null) return;
      final text = pendingContent.toString().trim();
      final time = _parseTime(timeText);
      if (text.isNotEmpty && time != null) {
        final dt = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );
        parsed.add(
          ParsedImportEntry(
            content: text,
            mood: pendingMood,
            createdAt: dt,
            localDate: InjoTimeFormat.localDateKey(dt),
          ),
        );
      }
      pendingTimeText = null;
      pendingMood = null;
      pendingContent.clear();
    }

    for (final rawLine in lines) {
      final line = rawLine.trimRight();

      if (line.startsWith('## ')) {
        flushPending();
        final heading = line.substring(3).trim();
        currentDate = _parseDateHeading(heading);
        continue;
      }

      if (line.startsWith('# ')) {
        flushPending();
        continue;
      }

      final match = _entryRegex.firstMatch(line.trimLeft());
      if (match != null && !rawLine.startsWith('  ')) {
        flushPending();
        pendingTimeText = match.group(1)?.trim();
        pendingMood = _parseMood(match.group(2)?.trim());
        pendingContent.write(match.group(3) ?? '');
        continue;
      }

      if (pendingTimeText != null) {
        if (rawLine.startsWith('  ')) {
          final indented = rawLine.substring(2);
          if (_metadataLineRegex.hasMatch(indented.trimLeft())) {
            continue;
          }
          pendingContent.writeln();
          pendingContent.write(indented);
        } else if (line.trim().isEmpty) {
          flushPending();
        }
      }
    }

    flushPending();
    return parsed;
  }

  Future<ImportResult> importMarkdown(
    String markdown,
    CheckInRepository repo,
  ) async {
    final candidates = parse(markdown);
    if (candidates.isEmpty) {
      return const ImportResult(imported: 0, skipped: 0);
    }

    final existingGroups = await repo.getAllGroupedByDate();
    final seen = <String>{};
    for (final group in existingGroups) {
      for (final entry in group.entries) {
        seen.add(_dedupeKey(entry.localDate, entry.createdAt, entry.content));
      }
    }

    var imported = 0;
    var skipped = 0;
    for (final candidate in candidates) {
      final key = _dedupeKey(
        candidate.localDate,
        candidate.createdAt,
        candidate.content,
      );
      if (seen.contains(key)) {
        skipped++;
        continue;
      }
      await repo.create(
        content: candidate.content,
        mood: candidate.mood,
        createdAt: candidate.createdAt,
      );
      seen.add(key);
      imported++;
    }

    return ImportResult(imported: imported, skipped: skipped);
  }

  /// Opens Android's Storage Access Framework document picker and imports the file.
  /// Returns `null` when the user cancels picking.
  Future<ImportResult?> pickAndImport(CheckInRepository repo) async {
    final content = await _channel.invokeMethod<String>('pickMarkdownFile');
    if (content == null) return null;
    return importMarkdown(content, repo);
  }

  static String _dedupeKey(String localDate, DateTime dt, String content) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$localDate|$hh:$mm|${content.trim()}';
  }

  static DateTime? _parseDateHeading(String heading) {
    try {
      return _fullDateFormat.parseStrict(heading);
    } catch (_) {}
    try {
      return _isoDateFormat.parseStrict(heading);
    } catch (_) {}
    return null;
  }

  static ({int hour, int minute})? _parseTime(String raw) {
    final m24 = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw);
    if (m24 != null) {
      final h = int.tryParse(m24.group(1)!);
      final m = int.tryParse(m24.group(2)!);
      if (h != null && m != null && h >= 0 && h < 24 && m >= 0 && m < 60) {
        return (hour: h, minute: m);
      }
    }

    final m12 = RegExp(
      r'^(\d{1,2}):(\d{2})\s*([AaPp][Mm])$',
    ).firstMatch(raw);
    if (m12 != null) {
      var h = int.tryParse(m12.group(1)!);
      final m = int.tryParse(m12.group(2)!);
      final isPm = m12.group(3)!.toUpperCase() == 'PM';
      if (h != null && m != null && h >= 1 && h <= 12 && m >= 0 && m < 60) {
        if (isPm && h != 12) h += 12;
        if (!isPm && h == 12) h = 0;
        return (hour: h, minute: m);
      }
    }
    return null;
  }

  static Mood? _parseMood(String? label) {
    if (label == null || label.isEmpty) return null;
    final lower = label.toLowerCase();
    for (final mood in Mood.values) {
      if (mood.label.toLowerCase() == lower) return mood;
    }
    return null;
  }
}

final markdownImportServiceProvider = Provider<MarkdownImportService>((ref) {
  return const MarkdownImportService();
});
