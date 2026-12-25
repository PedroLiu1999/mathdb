import 'package:material_ui/material_ui.dart';

import '../../../../data/repositories/mathdb_repository.dart';
import '../../../../data/services/course_progress_store.dart';
import '../../../../domain/models/math_course.dart';

enum CoursesMode { catalog, studyPath }

class CoursesViewModel extends ChangeNotifier {
  CoursesViewModel({
    required this.repository,
    required this.progressStore,
  });

  final MathDbRepository repository;
  final CourseProgressStore progressStore;

  CoursesMode _mode = CoursesMode.catalog;
  CoursesMode get mode => _mode;

  String _query = '';
  String get query => _query;

  String? _selectedField;
  String? get selectedField => _selectedField;

  String? _selectedLevel;
  String? get selectedLevel => _selectedLevel;

  MathCourse? _selectedCourse;
  MathCourse? get selectedCourse => _selectedCourse;

  MathLesson? _selectedLesson;
  MathLesson? get selectedLesson => _selectedLesson;

  final Set<String> _completedLessonIds = {};
  final Set<String> _solvedProblemIds = {};
  String? _lastOpenedCourseId;

  Set<String> get completedLessonIds => Set.unmodifiable(_completedLessonIds);
  Set<String> get solvedProblemIds => Set.unmodifiable(_solvedProblemIds);

  // Study path builder state
  String _studyQuery = '';
  String get studyQuery => _studyQuery;

  String _studyStartingLevel = 'undergraduate';
  String get studyStartingLevel => _studyStartingLevel;

  StudyPath? _generatedPath;
  StudyPath? get generatedPath => _generatedPath;

  bool _studyNotFound = false;
  bool get studyNotFound => _studyNotFound;

  Future<void> loadProgress() async {
    final snap = await progressStore.load();
    _completedLessonIds
      ..clear()
      ..addAll(snap.completedLessonIds);
    _solvedProblemIds
      ..clear()
      ..addAll(snap.solvedProblemIds);
    _lastOpenedCourseId = snap.lastOpenedCourseId;
    notifyListeners();
  }

  Future<void> _persistProgress() async {
    await progressStore.save(
      CourseProgressSnapshot(
        completedLessonIds: _completedLessonIds,
        solvedProblemIds: _solvedProblemIds,
        lastOpenedCourseId: _lastOpenedCourseId,
      ),
    );
  }

  List<MathCourse> get filteredCourses => repository.filterCourses(
        query: _query,
        primaryField: _selectedField,
        courseLevel: _selectedLevel,
      );

  int get totalCompletedLessons => _completedLessonIds.length;
  int get totalSolvedProblems => _solvedProblemIds.length;

  bool isLessonCompleted(String lessonId) =>
      _completedLessonIds.contains(lessonId);

  bool isProblemSolved(String problemId) =>
      _solvedProblemIds.contains(problemId);

  int completedLessonsInCourse(MathCourse course) =>
      course.lessons.where((l) => _completedLessonIds.contains(l.lessonId)).length;

  double courseCompletionFraction(MathCourse course) {
    if (course.lessons.isEmpty) return 0;
    return completedLessonsInCourse(course) / course.lessons.length;
  }

  void setMode(CoursesMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void setField(String? field) {
    if (_selectedField == field) return;
    _selectedField = field;
    notifyListeners();
  }

  void setLevel(String? level) {
    if (_selectedLevel == level) return;
    _selectedLevel = level;
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _selectedField = null;
    _selectedLevel = null;
    notifyListeners();
  }

  void openCourse(MathCourse course) {
    _mode = CoursesMode.catalog;
    _selectedCourse = course;
    _selectedLesson = null;
    _lastOpenedCourseId = course.courseId;
    notifyListeners();
    _persistProgress();
  }

  void openCourseById(String courseId) {
    final c = repository.getCourse(courseId);
    if (c != null) openCourse(c);
  }

  void openLesson(MathLesson lesson) {
    final parent = _selectedCourse ?? repository.getCourse(lesson.courseId);
    _selectedCourse = parent;
    _selectedLesson = lesson;
    _lastOpenedCourseId = parent?.courseId;
    notifyListeners();
    _persistProgress();
  }

  void backToCourse() {
    _selectedLesson = null;
    notifyListeners();
  }

  void backToCatalog() {
    _selectedLesson = null;
    _selectedCourse = null;
    notifyListeners();
  }

  void toggleLessonCompleted(String lessonId) {
    if (_completedLessonIds.contains(lessonId)) {
      _completedLessonIds.remove(lessonId);
    } else {
      _completedLessonIds.add(lessonId);
    }
    notifyListeners();
    _persistProgress();
  }

  void toggleProblemSolved(String problemId) {
    if (_solvedProblemIds.contains(problemId)) {
      _solvedProblemIds.remove(problemId);
    } else {
      _solvedProblemIds.add(problemId);
    }
    notifyListeners();
    _persistProgress();
  }

  void setStudyQuery(String q) {
    _studyQuery = q;
    notifyListeners();
  }

  void setStudyStartingLevel(String level) {
    if (_studyStartingLevel == level) return;
    _studyStartingLevel = level;
    if (_studyQuery.trim().isNotEmpty) {
      generateStudyPath();
    } else {
      notifyListeners();
    }
  }

  void generateStudyPath([String? overrideQuery]) {
    if (overrideQuery != null) {
      _studyQuery = overrideQuery;
    }
    final path = repository.generateStudyPath(
      targetQueryOrEntryId: _studyQuery,
      startingLevel: _studyStartingLevel,
    );
    _generatedPath = path;
    _studyNotFound = path == null && _studyQuery.trim().isNotEmpty;
    _mode = CoursesMode.studyPath;
    _selectedCourse = null;
    _selectedLesson = null;
    notifyListeners();
  }
}
