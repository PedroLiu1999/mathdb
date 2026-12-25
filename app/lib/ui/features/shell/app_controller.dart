import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/mathdb_repository.dart';
import '../../../data/services/app_preferences_store.dart';
import '../../../domain/models/math_entry.dart';
import '../courses/view_models/courses_view_model.dart';
import '../entries/view_models/entries_view_model.dart';
import '../path_finder/view_models/path_finder_view_model.dart';

enum AppTab {
  overview('Overview', Icons.grid_view_rounded),
  courses('Courses', Icons.school_outlined),
  entries('Entries', Icons.menu_book_outlined),
  bridges('Bridges', Icons.hub_outlined),
  pathFinder('Path finder', Icons.route_outlined),
  papers('Papers', Icons.article_outlined);

  const AppTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Coordinates cross-feature navigation, active tab, and theme mode.
class AppController extends ChangeNotifier {
  AppController({
    required this.repository,
    required this.coursesViewModel,
    required this.entriesViewModel,
    required this.pathFinderViewModel,
    this.preferencesStore,
  });

  final MathDbRepository repository;
  final CoursesViewModel coursesViewModel;
  final EntriesViewModel entriesViewModel;
  final PathFinderViewModel pathFinderViewModel;
  final AppPreferencesStore? preferencesStore;

  AppTab _activeTab = AppTab.overview;
  AppTab get activeTab => _activeTab;

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  void setTab(AppTab tab) {
    if (_activeTab == tab) return;
    _activeTab = tab;
    notifyListeners();
  }

  Future<void> loadPreferences() async {
    final store = preferencesStore;
    if (store == null) return;
    _themeMode = await store.loadThemeMode();
    notifyListeners();
  }

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    preferencesStore?.saveThemeMode(_themeMode);
  }

  void openEntriesWithFilter({
    String? primaryField,
    String? educationLevel,
    String? status,
    String? entryType,
    String? eraTier,
    String query = '',
  }) {
    entriesViewModel.applyFilter(
      EntryFilter(
        query: query,
        primaryField: primaryField,
        educationLevel: educationLevel,
        status: status,
        entryType: entryType,
        eraTier: eraTier,
      ),
    );
    _activeTab = AppTab.entries;
    notifyListeners();
  }

  void openEntryById(String entryId) {
    final entry = repository.getEntry(entryId);
    if (entry == null) return;
    entriesViewModel.selectEntry(entry);
    _activeTab = AppTab.entries;
    notifyListeners();
  }

  void openPathFrom(String startEntryId) {
    pathFinderViewModel.setStart(startEntryId);
    _activeTab = AppTab.pathFinder;
    notifyListeners();
  }

  void openCourseById(String courseId) {
    coursesViewModel.openCourseById(courseId);
    _activeTab = AppTab.courses;
    notifyListeners();
  }

  void openStudyPathForEntry(String entryId) {
    coursesViewModel.generateStudyPath(entryId);
    _activeTab = AppTab.courses;
    notifyListeners();
  }
}
