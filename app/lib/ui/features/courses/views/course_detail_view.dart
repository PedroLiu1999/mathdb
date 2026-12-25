import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/math_course.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';
import '../../shell/app_controller.dart';
import '../view_models/courses_view_model.dart';

class CourseDetailView extends StatelessWidget {
  const CourseDetailView({
    super.key,
    required this.course,
    required this.viewModel,
    required this.controller,
  });

  final MathCourse course;
  final CoursesViewModel viewModel;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final completedCount = viewModel.completedLessonsInCourse(course);
    final fraction = viewModel.courseCompletionFraction(course);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: viewModel.backToCatalog,
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('All courses'),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  border: Border.all(color: context.borderColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _MetaTag(
                          text: MathCourse.levelLabel(course.courseLevel)
                              .toUpperCase(),
                          color: context.brandAccent,
                        ),
                        _MetaTag(
                          text: course.primaryField,
                          color: context.secondaryTextColor,
                        ),
                        _MetaTag(
                          text: '${course.estimatedHours} h · '
                              '${course.lessonCount} lessons · '
                              '${course.problemCount} problems',
                          color: context.secondaryTextColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      course.title,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      course.subtitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: context.secondaryTextColor,
                          ),
                    ),
                    const SizedBox(height: 14),
                    MathText(
                      course.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            height: 1.55,
                          ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: fraction,
                              minHeight: 7,
                              backgroundColor:
                                  context.borderColor.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '$completedCount / ${course.lessonCount} completed',
                          style: mathDbMonoStyle(
                            fontSize: 11,
                            color: context.secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'PREREQUISITES',
                      style: mathDbMonoStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: context.secondaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      course.prerequisitesSummary,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.secondaryTextColor,
                            height: 1.45,
                          ),
                    ),
                    if (course.prerequisiteCourseIds.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final pid in course.prerequisiteCourseIds)
                            ActionChip(
                              avatar: const Icon(Icons.school_outlined, size: 15),
                              label: Text(
                                controller.repository.getCourse(pid)?.title ??
                                    pid,
                              ),
                              onPressed: () => viewModel.openCourseById(pid),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'WHAT YOU WILL LEARN',
                      style: mathDbMonoStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: context.secondaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final outcome in course.learningOutcomes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Icon(
                                Icons.arrow_right,
                                size: 16,
                                color: context.brandAccent,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                outcome,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(height: 1.45),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Syllabus',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 10),
              for (final lesson in course.lessons) ...[
                _LessonSyllabusTile(
                  lesson: lesson,
                  completed: viewModel.isLessonCompleted(lesson.lessonId),
                  solvedCount: lesson.worksheet.problems
                      .where(
                          (p) => viewModel.isProblemSolved(p.problemId))
                      .length,
                  onTap: () => viewModel.openLesson(lesson),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonSyllabusTile extends StatelessWidget {
  const _LessonSyllabusTile({
    required this.lesson,
    required this.completed,
    required this.solvedCount,
    required this.onTap,
  });

  final MathLesson lesson;
  final bool completed;
  final int solvedCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final totalProblems = lesson.worksheet.problems.length;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          border: Border.all(
            color: completed
                ? context.brandAccent.withValues(alpha: 0.5)
                : context.borderColor,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: completed
                    ? context.brandAccent
                    : context.brandAccent
                        .withValues(alpha: context.isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: completed
                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                  : Text(
                      '${lesson.orderIndex}',
                      style: mathDbMonoStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: context.brandAccent,
                      ),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  MathText(
                    lesson.summary,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.secondaryTextColor,
                          height: 1.45,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        '${lesson.estimatedMinutes} min',
                        style: mathDbMonoStyle(
                          fontSize: 10.5,
                          color: context.secondaryTextColor,
                        ),
                      ),
                      Text(
                        'Illustration: ${lesson.illustration.diagramType.replaceAll('_', ' ')}',
                        style: mathDbMonoStyle(
                          fontSize: 10.5,
                          color: context.secondaryTextColor,
                        ),
                      ),
                      Text(
                        'Worksheet: $solvedCount/$totalProblems solved',
                        style: mathDbMonoStyle(
                          fontSize: 10.5,
                          color: context.brandAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios,
                size: 14, color: context.secondaryTextColor),
          ],
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: context.isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: mathDbMonoStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
