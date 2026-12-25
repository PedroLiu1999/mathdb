import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/math_course.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';
import '../../shell/app_controller.dart';
import '../view_models/courses_view_model.dart';
import 'course_detail_view.dart';
import 'lesson_detail_view.dart';

class CoursesView extends StatelessWidget {
  const CoursesView({
    super.key,
    required this.viewModel,
    required this.controller,
  });

  final CoursesViewModel viewModel;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final lesson = viewModel.selectedLesson;
        final course = viewModel.selectedCourse;
        if (lesson != null && course != null) {
          return LessonDetailView(
            course: course,
            lesson: lesson,
            viewModel: viewModel,
            controller: controller,
          );
        }
        if (course != null) {
          return CourseDetailView(
            course: course,
            viewModel: viewModel,
            controller: controller,
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CoursesHeader(viewModel: viewModel, controller: controller),
                  const SizedBox(height: 18),
                  if (viewModel.mode == CoursesMode.catalog)
                    _CatalogBody(viewModel: viewModel)
                  else
                    _StudyPathBody(
                      viewModel: viewModel,
                      controller: controller,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CoursesHeader extends StatelessWidget {
  const _CoursesHeader({required this.viewModel, required this.controller});

  final CoursesViewModel viewModel;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final stats = controller.repository.getStats();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GUIDED COURSES & WORKSHEETS',
                  style: mathDbMonoStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.brandAccent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Learn any mathematical topic, step by step',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${stats.courseCount} courses · ${stats.lessonCount} lessons · '
                  '${stats.worksheetProblemCount} worksheet problems with full worked solutions',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.secondaryTextColor,
                      ),
                ),
              ],
            ),
            SegmentedButton<CoursesMode>(
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.standard,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              segments: const [
                ButtonSegment(
                  value: CoursesMode.catalog,
                  icon: Icon(Icons.school_outlined, size: 17),
                  label: Text('Curated courses', softWrap: false, maxLines: 1),
                ),
                ButtonSegment(
                  value: CoursesMode.studyPath,
                  icon: Icon(Icons.explore_outlined, size: 17),
                  label: Text('Study any topic', softWrap: false, maxLines: 1),
                ),
              ],
              selected: {viewModel.mode},
              onSelectionChanged: (s) => viewModel.setMode(s.first),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (viewModel.totalCompletedLessons > 0 ||
            viewModel.totalSolvedProblems > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: context.brandAccent
                  .withValues(alpha: context.isDark ? 0.14 : 0.07),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.trending_up, size: 16, color: context.brandAccent),
                const SizedBox(width: 8),
                Text(
                  'Your progress: ${viewModel.totalCompletedLessons} lessons completed · '
                  '${viewModel.totalSolvedProblems} worksheet problems solved',
                  style: mathDbMonoStyle(
                    fontSize: 11,
                    color: context.inkColor,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CatalogBody extends StatelessWidget {
  const _CatalogBody({required this.viewModel});

  final CoursesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final fields = <String>{
      for (final c in viewModel.repository.allCourses) c.primaryField,
    }.toList()
      ..sort((a, b) {
        if (a == 'Cross-Field') return -1;
        if (b == 'Cross-Field') return 1;
        return a.compareTo(b);
      });

    final courses = viewModel.filteredCourses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 280,
              child: TextField(
                onChanged: viewModel.setQuery,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, size: 18),
                  hintText: 'Search courses or lessons...',
                  isDense: true,
                ),
              ),
            ),
            DropdownButton<String?>(
              value: viewModel.selectedField,
              hint: const Text('All fields'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All fields'),
                ),
                for (final f in fields)
                  DropdownMenuItem<String?>(
                    value: f,
                    child: SizedBox(
                      width: 230,
                      child: Text(f, overflow: TextOverflow.ellipsis),
                    ),
                  ),
              ],
              onChanged: viewModel.setField,
            ),
            if (viewModel.query.isNotEmpty ||
                viewModel.selectedField != null ||
                viewModel.selectedLevel != null)
              TextButton.icon(
                onPressed: viewModel.clearFilters,
                icon: const Icon(Icons.close, size: 15),
                label: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final lv in [
              (null, 'All levels'),
              ('foundations', 'Foundations'),
              ('undergraduate', 'Undergraduate'),
              ('graduate', 'Graduate'),
              ('research_frontier', 'Research Frontier'),
            ])
              FilterChip(
                label: Text(lv.$2),
                selected: viewModel.selectedLevel == lv.$1,
                onSelected: (_) => viewModel.setLevel(lv.$1),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (courses.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              border: Border.all(color: context.borderColor),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Text(
                  'No curated courses match your filters.',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    viewModel.setMode(CoursesMode.studyPath);
                  },
                  child: const Text('Try generating a custom Study Path'),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 920
                  ? 3
                  : (constraints.maxWidth >= 600 ? 2 : 1);
              final spacing = 14.0;
              final cardW = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final c in courses)
                    SizedBox(
                      width: cardW,
                      child: _CourseCard(
                        course: c,
                        completedLessons:
                            viewModel.completedLessonsInCourse(c),
                        fraction: viewModel.courseCompletionFraction(c),
                        onTap: () => viewModel.openCourse(c),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.completedLessons,
    required this.fraction,
    required this.onTap,
  });

  final MathCourse course;
  final int completedLessons;
  final double fraction;
  final VoidCallback onTap;

  Color _levelColor(BuildContext context) {
    final isDark = context.isDark;
    return switch (course.courseLevel) {
      'foundations' =>
        isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
      'undergraduate' =>
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
      'graduate' =>
        isDark ? const Color(0xFFC084FC) : const Color(0xFF7E22CE),
      'research_frontier' =>
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      _ => context.brandAccent,
    };
  }

  @override
  Widget build(BuildContext context) {
    final lvColor = _levelColor(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          border: Border.all(
            color: course.isCrossField
                ? context.brandAccent.withValues(alpha: 0.45)
                : context.borderColor,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: lvColor.withValues(alpha: context.isDark ? 0.18 : 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    MathCourse.levelLabel(course.courseLevel).toUpperCase(),
                    style: mathDbMonoStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: lvColor,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${course.estimatedHours} h',
                  style: mathDbMonoStyle(
                    fontSize: 10.5,
                    color: context.secondaryTextColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              course.title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              course.subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.secondaryTextColor,
                    height: 1.4,
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Text(
              course.isCrossField ? 'CROSS-FIELD LADDER' : course.track.toUpperCase(),
              style: mathDbMonoStyle(
                fontSize: 9.5,
                color: context.secondaryTextColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 4,
                backgroundColor: context.borderColor.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$completedLessons/${course.lessonCount} lessons · '
              '${course.problemCount} problems',
              style: mathDbMonoStyle(
                fontSize: 10,
                color: context.secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudyPathBody extends StatefulWidget {
  const _StudyPathBody({
    required this.viewModel,
    required this.controller,
  });

  final CoursesViewModel viewModel;
  final AppController controller;

  @override
  State<_StudyPathBody> createState() => _StudyPathBodyState();
}

class _StudyPathBodyState extends State<_StudyPathBody> {
  late final TextEditingController _textCtrl;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(text: widget.viewModel.studyQuery);
  }

  @override
  void didUpdateWidget(covariant _StudyPathBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel.studyQuery != _textCtrl.text &&
        widget.viewModel.studyQuery.isNotEmpty) {
      _textCtrl.text = widget.viewModel.studyQuery;
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final path = vm.generatedPath;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            border: Border.all(color: context.borderColor),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Generate a prerequisite-ordered Study Path to any of the '
                '${widget.controller.repository.allEntries.length} verified entries.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.secondaryTextColor,
                    ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 340,
                    child: TextField(
                      controller: _textCtrl,
                      onChanged: vm.setStudyQuery,
                      onSubmitted: (_) => vm.generateStudyPath(),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search, size: 18),
                        hintText:
                            'e.g. Riemann hypothesis, Langlands, P vs NP...',
                        isDense: true,
                      ),
                    ),
                  ),
                  DropdownButton<String>(
                    value: vm.studyStartingLevel,
                    items: const [
                      DropdownMenuItem(
                        value: 'primary',
                        child: Text('Start: Primary / Intuition'),
                      ),
                      DropdownMenuItem(
                        value: 'secondary',
                        child: Text('Start: Secondary'),
                      ),
                      DropdownMenuItem(
                        value: 'undergraduate',
                        child: Text('Start: Undergraduate'),
                      ),
                      DropdownMenuItem(
                        value: 'graduate',
                        child: Text('Start: Graduate'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) vm.setStudyStartingLevel(v);
                    },
                  ),
                  FilledButton.icon(
                    onPressed: () => vm.generateStudyPath(_textCtrl.text),
                    icon: const Icon(Icons.route, size: 17),
                    label: const Text('Build study path'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final sample in [
                    'Riemann Hypothesis',
                    'Mirror symmetry',
                    'Godel',
                    'Langlands',
                  ])
                    ActionChip(
                      label: Text(sample),
                      onPressed: () {
                        _textCtrl.text = sample;
                        vm.generateStudyPath(sample);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (vm.studyNotFound)
          Text(
            'No matching entry found for "${vm.studyQuery}". Try a broader term.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.secondaryTextColor,
                ),
          ),
        if (path != null) ...[
          Text(
            'Study Path → ${path.targetName}',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            '${path.steps.length} steps ordered from foundational roots to target',
            style: mathDbMonoStyle(
              fontSize: 11,
              color: context.secondaryTextColor,
            ),
          ),
          const SizedBox(height: 12),
          for (final step in path.steps) ...[
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => widget.controller.openEntryById(step.entryId),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  border: Border.all(
                    color: step.connectionKind == 'target'
                        ? context.brandAccent
                        : context.borderColor,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: step.connectionKind == 'target'
                            ? context.brandAccent
                            : context.brandAccent
                                .withValues(alpha: context.isDark ? 0.18 : 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${step.stepNumber}',
                        style: mathDbMonoStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: step.connectionKind == 'target'
                              ? Colors.white
                              : context.brandAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                step.name,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${step.educationLevel} · ${step.eraTier}'
                                '${step.yearFormulated != null ? ' · ${step.yearFormulated}' : ''}',
                                style: mathDbMonoStyle(
                                  fontSize: 10,
                                  color: context.secondaryTextColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          MathText(
                            step.statementSummary,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(height: 1.45),
                          ),
                          if (step.mechanism != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Bridge: ${step.mechanism}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: context.brandAccent,
                                    fontStyle: FontStyle.italic,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (path.relatedCourses.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Recommended curated courses',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                for (final c in path.relatedCourses)
                  ActionChip(
                    avatar: const Icon(Icons.school_outlined, size: 16),
                    label: Text(c.title),
                    onPressed: () => vm.openCourse(c),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}
