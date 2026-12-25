import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mathdb_app/data/services/app_preferences_store.dart';
import 'package:mathdb_app/data/services/course_progress_store.dart';
import 'package:mathdb_app/data/services/course_progress_store_io.dart';

void main() {
  group('FileCourseProgressStore', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('mathdb_progress_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('persists versioned JSON atomically, reloads, and clears', () async {
      final store = FileCourseProgressStore(
        directoryProvider: () async => tempDir,
      );

      final initial = await store.load();
      expect(initial.completedLessonIds, isEmpty);
      expect(initial.solvedProblemIds, isEmpty);
      expect(initial.lastOpenedCourseId, isNull);

      await store.save(
        const CourseProgressSnapshot(
          completedLessonIds: {'lsn-nt-1', 'lsn-nt-2'},
          solvedProblemIds: {'prb-nt-1'},
          lastOpenedCourseId: 'crs-nt-euclid-primes-and-triples',
        ),
      );

      final file = File('${tempDir.path}/mathdb_progress_v1.json');
      expect(file.existsSync(), isTrue);
      final raw = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      expect(raw['schema_version'], 1);
      expect(raw['completed_lesson_ids'], ['lsn-nt-1', 'lsn-nt-2']);
      expect(raw['solved_problem_ids'], ['prb-nt-1']);
      expect(raw['last_opened_course_id'], 'crs-nt-euclid-primes-and-triples');

      // Reload from a fresh store instance.
      final reloaded = await FileCourseProgressStore(
        directoryProvider: () async => tempDir,
      ).load();
      expect(reloaded.completedLessonIds, {'lsn-nt-1', 'lsn-nt-2'});
      expect(reloaded.solvedProblemIds, {'prb-nt-1'});
      expect(reloaded.lastOpenedCourseId, 'crs-nt-euclid-primes-and-triples');

      await store.clear();
      expect(file.existsSync(), isFalse);
    });

    test('recovers gracefully from corrupt progress file', () async {
      final file = File('${tempDir.path}/mathdb_progress_v1.json');
      file.writeAsStringSync('{not valid json');

      final store = FileCourseProgressStore(
        directoryProvider: () async => tempDir,
      );
      final snap = await store.load();
      expect(snap.completedLessonIds, isEmpty);
      expect(snap.solvedProblemIds, isEmpty);
    });
  });

  test('InMemoryAppPreferencesStore persists theme mode', () async {
    final prefs = InMemoryAppPreferencesStore();
    expect(await prefs.loadThemeMode(), ThemeMode.light);
    await prefs.saveThemeMode(ThemeMode.dark);
    expect(await prefs.loadThemeMode(), ThemeMode.dark);
  });
}
