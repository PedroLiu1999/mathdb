import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mathdb_app/data/repositories/mathdb_repository.dart';
import 'package:mathdb_app/data/services/app_preferences_store.dart';
import 'package:mathdb_app/data/services/course_progress_store.dart';
import 'package:mathdb_app/data/services/mathdb_asset_service.dart';
import 'package:mathdb_app/main.dart';

import 'repository_test.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('MathDbApp renders overview and navigates across tabs',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = MathDbRepository(
      assetService: MathDbAssetService(injectedBundle: buildTestBundle()),
    );

    await tester.pumpWidget(
      MathDbApp(
        repository: repo,
        progressStore: InMemoryCourseProgressStore(),
        preferencesStore: InMemoryAppPreferencesStore(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('100% PROVENANCE VERIFIED'), findsOneWidget);
    expect(find.text('Education ladder'), findsOneWidget);
    expect(find.text('12 MSC2020 domains'), findsOneWidget);

    // Navigate to Courses, open course & lesson, reveal hint/solution
    await tester.tap(find.text('Courses').first);
    await tester.pumpAndSettle();
    expect(find.text('Foundations of Proof & Symmetry'), findsOneWidget);
    await tester.tap(find.text('Foundations of Proof & Symmetry'));
    await tester.pumpAndSettle();
    expect(find.text('Limits of Self-Proof'), findsOneWidget);
    await tester.tap(find.text('Limits of Self-Proof'));
    await tester.pumpAndSettle();
    expect(find.text('MOTIVATION'), findsOneWidget);
    expect(find.text('COMMON EXAMPLE'), findsOneWidget);
    expect(find.text('Worksheet: Limits of Proof'), findsOneWidget);
    await tester.ensureVisible(find.text('Show hint').first);
    await tester.tap(find.text('Show hint').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Recall the definition of consistency.'), findsOneWidget);
    await tester.ensureVisible(find.text('Reveal answer & solution').first);
    await tester.tap(find.text('Reveal answer & solution').first);
    await tester.pumpAndSettle();
    expect(find.text('ANSWER'), findsOneWidget);
    expect(find.text('WORKED SOLUTION'), findsOneWidget);

    // Navigate to Entries
    await tester.tap(find.text('Entries').first);
    await tester.pumpAndSettle();
    expect(find.text('3 entries'), findsOneWidget);

    // Navigate to Bridges
    await tester.tap(find.text('Bridges').first);
    await tester.pumpAndSettle();
    expect(find.text('12×12 domain bridge matrix'), findsOneWidget);
    expect(find.text('1 bridges'), findsOneWidget);

    // Navigate to Path finder
    await tester.tap(find.text('Path finder').first);
    await tester.pumpAndSettle();
    expect(find.text('Shortest-path explorer'), findsOneWidget);

    // Navigate to Papers
    await tester.tap(find.text('Papers').first);
    await tester.pumpAndSettle();
    expect(find.text('Source papers'), findsOneWidget);
    expect(find.text('Langlands and Mirror Symmetry Survey'), findsOneWidget);

    // Toggle theme
    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();
    expect(find.text('Light mode'), findsOneWidget);
  });
}
