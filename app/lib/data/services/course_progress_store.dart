import 'dart:convert';

import 'course_progress_store_web.dart'
    if (dart.library.io) 'course_progress_store_io.dart' as platform_store;

class CourseProgressSnapshot {
  const CourseProgressSnapshot({
    this.schemaVersion = currentSchemaVersion,
    this.completedLessonIds = const {},
    this.solvedProblemIds = const {},
    this.lastOpenedCourseId,
  });

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final Set<String> completedLessonIds;
  final Set<String> solvedProblemIds;
  final String? lastOpenedCourseId;

  Map<String, dynamic> toJson() => {
        'schema_version': schemaVersion,
        'completed_lesson_ids': completedLessonIds.toList()..sort(),
        'solved_problem_ids': solvedProblemIds.toList()..sort(),
        'last_opened_course_id': lastOpenedCourseId,
      };

  String toJsonString() => jsonEncode(toJson());

  factory CourseProgressSnapshot.fromJson(Map<String, dynamic> json) {
    return CourseProgressSnapshot(
      schemaVersion: (json['schema_version'] as num?)?.toInt() ?? 1,
      completedLessonIds:
          (json['completed_lesson_ids'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toSet(),
      solvedProblemIds:
          (json['solved_problem_ids'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toSet(),
      lastOpenedCourseId: json['last_opened_course_id'] as String?,
    );
  }

  factory CourseProgressSnapshot.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Progress payload must be a JSON object.');
    }
    return CourseProgressSnapshot.fromJson(decoded);
  }
}

/// Abstract persistence interface for learner progress (stored separately from
/// lightweight app preferences on mobile and desktop).
abstract class CourseProgressStore {
  Future<CourseProgressSnapshot> load();
  Future<void> save(CourseProgressSnapshot snapshot);
  Future<void> clear();
}

/// Creates the default platform store:
/// - Android / iOS / Linux / desktop: dedicated `mathdb_progress_v1.json` file
///   in the application documents directory.
/// - Web / Wasm: versioned JSON record under `mathdb_progress_v1`.
CourseProgressStore createDefaultCourseProgressStore() =>
    platform_store.createPlatformCourseProgressStore();

/// Deterministic in-memory store used in unit and widget tests.
class InMemoryCourseProgressStore implements CourseProgressStore {
  CourseProgressSnapshot _snapshot = const CourseProgressSnapshot();

  @override
  Future<CourseProgressSnapshot> load() async => _snapshot;

  @override
  Future<void> save(CourseProgressSnapshot snapshot) async {
    _snapshot = CourseProgressSnapshot(
      schemaVersion: snapshot.schemaVersion,
      completedLessonIds: Set<String>.from(snapshot.completedLessonIds),
      solvedProblemIds: Set<String>.from(snapshot.solvedProblemIds),
      lastOpenedCourseId: snapshot.lastOpenedCourseId,
    );
  }

  @override
  Future<void> clear() async {
    _snapshot = const CourseProgressSnapshot();
  }
}
