import 'package:shared_preferences/shared_preferences.dart';

import 'course_progress_store.dart';

/// Returns the platform-appropriate default [CourseProgressStore] for Web/Wasm:
/// a single versioned JSON payload in browser `localStorage`.
CourseProgressStore createPlatformCourseProgressStore() =>
    WebCourseProgressStore();

/// Web learner progress store keeping a single versioned JSON record separate
/// from individual UI preference keys.
class WebCourseProgressStore implements CourseProgressStore {
  static const _progressKey = 'mathdb_progress_v1';

  @override
  Future<CourseProgressSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_progressKey);
    if (raw == null || raw.isEmpty) {
      return const CourseProgressSnapshot();
    }
    try {
      return CourseProgressSnapshot.fromJsonString(raw);
    } on FormatException {
      return const CourseProgressSnapshot();
    }
  }

  @override
  Future<void> save(CourseProgressSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_progressKey, snapshot.toJsonString());
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_progressKey);
  }
}
