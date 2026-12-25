import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'course_progress_store.dart';

/// Returns the platform-appropriate default [CourseProgressStore] for IO platforms
/// (Android, iOS, Linux, macOS, Windows): a dedicated versioned JSON file in the
/// app documents directory, separate from `SharedPreferences` / `NSUserDefaults`.
CourseProgressStore createPlatformCourseProgressStore() =>
    FileCourseProgressStore();

/// File-backed learner progress store with atomic temp-file writes.
class FileCourseProgressStore implements CourseProgressStore {
  FileCourseProgressStore({
    Future<Directory> Function()? directoryProvider,
    this.fileName = 'mathdb_progress_v1.json',
  }) : _directoryProvider =
            directoryProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _directoryProvider;
  final String fileName;

  Future<File> _resolveFile() async {
    final dir = await _directoryProvider();
    return File('${dir.path}${Platform.pathSeparator}$fileName');
  }

  @override
  Future<CourseProgressSnapshot> load() async {
    try {
      final file = await _resolveFile();
      if (!await file.exists()) {
        return const CourseProgressSnapshot();
      }
      final raw = await file.readAsString();
      return CourseProgressSnapshot.fromJsonString(raw);
    } on FormatException {
      return const CourseProgressSnapshot();
    } on FileSystemException {
      return const CourseProgressSnapshot();
    }
  }

  @override
  Future<void> save(CourseProgressSnapshot snapshot) async {
    final file = await _resolveFile();
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(snapshot.toJsonString(), flush: true);
    await tmp.rename(file.path);
  }

  @override
  Future<void> clear() async {
    final file = await _resolveFile();
    if (await file.exists()) {
      await file.delete();
    }
  }
}
