import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'data/repositories/mathdb_repository.dart';
import 'data/services/app_preferences_store.dart';
import 'data/services/course_progress_store.dart';
import 'data/services/mathdb_asset_service.dart';
import 'ui/core/theme/mathdb_theme.dart';
import 'ui/core/widgets/mathdb_logo.dart';
import 'ui/features/bridges/view_models/bridges_view_model.dart';
import 'ui/features/courses/view_models/courses_view_model.dart';
import 'ui/features/entries/view_models/entries_view_model.dart';
import 'ui/features/overview/view_models/overview_view_model.dart';
import 'ui/features/papers/view_models/papers_view_model.dart';
import 'ui/features/path_finder/view_models/path_finder_view_model.dart';
import 'ui/features/shell/app_controller.dart';
import 'ui/features/shell/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;
  runApp(MathDbApp(repository: MathDbRepository(assetService: const MathDbAssetService())));
}

class MathDbApp extends StatefulWidget {
  const MathDbApp({
    super.key,
    required this.repository,
    this.progressStore,
    this.preferencesStore,
  });

  final MathDbRepository repository;
  final CourseProgressStore? progressStore;
  final AppPreferencesStore? preferencesStore;

  @override
  State<MathDbApp> createState() => _MathDbAppState();
}

class _MathDbAppState extends State<MathDbApp> {
  late final Future<void> _loadFuture;
  AppController? _controller;
  OverviewViewModel? _overviewVm;
  CoursesViewModel? _coursesVm;
  EntriesViewModel? _entriesVm;
  BridgesViewModel? _bridgesVm;
  PathFinderViewModel? _pathVm;
  PapersViewModel? _papersVm;

  @override
  void initState() {
    super.initState();
    _loadFuture = _init();
  }

  Future<void> _init() async {
    await widget.repository.load();
    _overviewVm = OverviewViewModel(repository: widget.repository);
    _coursesVm = CoursesViewModel(
      repository: widget.repository,
      progressStore:
          widget.progressStore ?? createDefaultCourseProgressStore(),
    );
    await _coursesVm!.loadProgress();
    _entriesVm = EntriesViewModel(repository: widget.repository);
    _bridgesVm = BridgesViewModel(repository: widget.repository);
    _pathVm = PathFinderViewModel(repository: widget.repository);
    _papersVm = PapersViewModel(repository: widget.repository);
    _controller = AppController(
      repository: widget.repository,
      coursesViewModel: _coursesVm!,
      entriesViewModel: _entriesVm!,
      pathFinderViewModel: _pathVm!,
      preferencesStore:
          widget.preferencesStore ?? SharedPreferencesAppPreferencesStore(),
    );
    await _controller!.loadPreferences();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _overviewVm?.dispose();
    _coursesVm?.dispose();
    _entriesVm?.dispose();
    _bridgesVm?.dispose();
    _pathVm?.dispose();
    _papersVm?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return MaterialApp(
            title: 'MathDB',
            debugShowCheckedModeBanner: false,
            theme: buildMathDbTheme(Brightness.light),
            home: const Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MathDbLogo.symbol(size: 56),
                    SizedBox(height: 16),
                    SizedBox(
                      width: 140,
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                    SizedBox(height: 12),
                    Text('Loading MathDB knowledge graph...'),
                  ],
                ),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return MaterialApp(
            title: 'MathDB',
            debugShowCheckedModeBanner: false,
            theme: buildMathDbTheme(Brightness.light),
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const MathDbLogo.symbol(size: 48),
                      const SizedBox(height: 16),
                      Text(
                        'Failed to load MathDB bundle',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('${snapshot.error}'),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final controller = _controller!;
        return ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return MaterialApp(
              title: 'MathDB',
              debugShowCheckedModeBanner: false,
              theme: buildMathDbTheme(Brightness.light),
              darkTheme: buildMathDbTheme(Brightness.dark),
              themeMode: controller.themeMode,
              home: AppShell(
                controller: controller,
                overviewViewModel: _overviewVm!,
                coursesViewModel: _coursesVm!,
                entriesViewModel: _entriesVm!,
                bridgesViewModel: _bridgesVm!,
                pathFinderViewModel: _pathVm!,
                papersViewModel: _papersVm!,
              ),
            );
          },
        );
      },
    );
  }
}
