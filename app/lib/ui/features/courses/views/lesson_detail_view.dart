import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/math_course.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';
import '../../shell/app_controller.dart';
import '../view_models/courses_view_model.dart';
import '../widgets/lesson_illustration_card.dart';
import '../widgets/lesson_rich_text.dart';
import '../widgets/lesson_worksheet_section.dart';

class LessonDetailView extends StatelessWidget {
  const LessonDetailView({
    super.key,
    required this.course,
    required this.lesson,
    required this.viewModel,
    required this.controller,
  });

  final MathCourse course;
  final MathLesson lesson;
  final CoursesViewModel viewModel;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final completed = viewModel.isLessonCompleted(lesson.lessonId);
    final idx = course.lessons.indexWhere((l) => l.lessonId == lesson.lessonId);
    final prevLesson = idx > 0 ? course.lessons[idx - 1] : null;
    final nextLesson =
        idx >= 0 && idx < course.lessons.length - 1 ? course.lessons[idx + 1] : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Breadcrumb
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: viewModel.backToCatalog,
                    icon: const Icon(Icons.school_outlined, size: 15),
                    label: const Text('Courses'),
                  ),
                  Icon(Icons.chevron_right,
                      size: 16, color: context.secondaryTextColor),
                  TextButton(
                    onPressed: viewModel.backToCourse,
                    child: Text(course.title),
                  ),
                  Icon(Icons.chevron_right,
                      size: 16, color: context.secondaryTextColor),
                  Text(
                    'Lesson ${lesson.orderIndex}',
                    style: mathDbMonoStyle(
                      fontSize: 11.5,
                      color: context.secondaryTextColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Lesson header
              Container(
                padding: const EdgeInsets.all(20),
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
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: context.brandAccent
                                .withValues(alpha: context.isDark ? 0.2 : 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'LESSON ${lesson.orderIndex} OF ${course.lessons.length}',
                            style: mathDbMonoStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: context.brandAccent,
                            ),
                          ),
                        ),
                        Text(
                          '${lesson.estimatedMinutes} min read & practice',
                          style: mathDbMonoStyle(
                            fontSize: 11,
                            color: context.secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      lesson.title,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 6),
                    MathText(
                      lesson.summary,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: context.secondaryTextColor,
                            height: 1.45,
                          ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'LEARNING OBJECTIVES',
                      style: mathDbMonoStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: context.secondaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final obj in lesson.learningObjectives)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Icon(
                                Icons.check_circle_outline,
                                size: 15,
                                color: context.brandAccent,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: MathText(
                                obj,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () =>
                          viewModel.toggleLessonCompleted(lesson.lessonId),
                      icon: Icon(
                        completed
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 18,
                      ),
                      label: Text(
                        completed ? 'Lesson completed' : 'Mark lesson complete',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 1. Motivation
              _SectionCard(
                icon: Icons.bolt_outlined,
                eyebrow: 'MOTIVATION',
                title: 'Why this idea matters',
                accent: context.isDark
                    ? const Color(0xFFFBBF24)
                    : const Color(0xFFB45309),
                child: LessonRichText(
                  lesson.motivation,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.6,
                      ),
                ),
              ),
              const SizedBox(height: 18),

              // 2. Common Example
              _SectionCard(
                icon: Icons.calculate_outlined,
                eyebrow: 'COMMON EXAMPLE',
                title: lesson.commonExample.title,
                accent: context.isDark
                    ? const Color(0xFF4ADE80)
                    : const Color(0xFF15803D),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LessonRichText(
                      lesson.commonExample.setup,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            height: 1.55,
                          ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0;
                        i < lesson.commonExample.steps.length;
                        i++) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: context.brandAccent.withValues(
                                  alpha: context.isDark ? 0.2 : 0.1,
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Text(
                                '${i + 1}',
                                style: mathDbMonoStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: context.brandAccent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: LessonRichText(
                                lesson.commonExample.steps[i],
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(height: 1.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: context.borderColor),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: LessonRichText(
                        'Takeaway: ${lesson.commonExample.takeaway}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.45,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 3. Illustration
              LessonIllustrationCard(illustration: lesson.illustration),
              const SizedBox(height: 18),

              // 4. Guided Explanation
              _SectionCard(
                icon: Icons.menu_book_outlined,
                eyebrow: 'GUIDED EXPLANATION',
                title: 'From intuition to verified theory',
                accent: context.brandAccent,
                child: LessonRichText(
                  lesson.bodyMarkdown,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.65,
                      ),
                ),
              ),
              const SizedBox(height: 18),

              // 5. Anchored MathDB Entities & Papers
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  border: Border.all(color: context.borderColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ANCHORED MATHDB ENTRIES',
                      style: mathDbMonoStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: context.secondaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final eid in lesson.entryIds)
                          ActionChip(
                            backgroundColor: context.subtleSurfaceColor,
                            side: BorderSide(color: context.borderColor),
                            avatar: Icon(Icons.link,
                                size: 15, color: context.brandAccent),
                            label: Text(
                              controller.repository.getEntry(eid)?.name ?? eid,
                              style: TextStyle(color: context.inkColor),
                            ),
                            onPressed: () => controller.openEntryById(eid),
                          ),
                      ],
                    ),
                    if (lesson.bridgeIds.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'CROSS-FIELD BRIDGES',
                        style: mathDbMonoStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: context.secondaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final bid in lesson.bridgeIds)
                            Chip(
                              backgroundColor: context.subtleSurfaceColor,
                              side: BorderSide(color: context.borderColor),
                              avatar: Icon(Icons.hub_outlined,
                                  size: 15, color: context.secondaryTextColor),
                              label: Text(
                                bid,
                                style: mathDbMonoStyle(
                                  fontSize: 10.5,
                                  color: context.inkColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (lesson.paperIds.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'SOURCE PAPERS',
                        style: mathDbMonoStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: context.secondaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final pid in lesson.paperIds)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• ${controller.repository.getPaper(pid)?.title ?? pid} ($pid)',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: context.secondaryTextColor,
                                    ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 6. Full Worksheet & Worked Solutions
              LessonWorksheetSection(
                courseTitle: course.title,
                lessonTitle: lesson.title,
                worksheet: lesson.worksheet,
                solvedProblemIds: viewModel.solvedProblemIds,
                onToggleSolved: viewModel.toggleProblemSolved,
              ),
              const SizedBox(height: 22),

              // Prev / Next lesson navigation
              Row(
                children: [
                  if (prevLesson != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => viewModel.openLesson(prevLesson),
                        icon: const Icon(Icons.arrow_back, size: 16),
                        label: Text(
                          'Prev: ${prevLesson.title}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(width: 12),
                  if (nextLesson != null)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => viewModel.openLesson(nextLesson),
                        icon: const Icon(Icons.arrow_forward, size: 16),
                        label: Text(
                          'Next: ${nextLesson.title}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: viewModel.backToCourse,
                        icon: const Icon(Icons.list_alt, size: 16),
                        label: const Text('Back to syllabus'),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.accent,
    required this.child,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                eyebrow,
                style: mathDbMonoStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
