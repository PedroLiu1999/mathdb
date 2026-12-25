import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/math_course.dart';
import '../../../core/theme/mathdb_theme.dart';
import 'lesson_rich_text.dart';

/// Interactive scaffolded worksheet with hints, revealable answers,
/// full step-by-step worked solutions, persisted completion checkboxes,
/// and Markdown copy buttons.
class LessonWorksheetSection extends StatefulWidget {
  const LessonWorksheetSection({
    super.key,
    required this.courseTitle,
    required this.lessonTitle,
    required this.worksheet,
    required this.solvedProblemIds,
    required this.onToggleSolved,
  });

  final String courseTitle;
  final String lessonTitle;
  final LessonWorksheet worksheet;
  final Set<String> solvedProblemIds;
  final ValueChanged<String> onToggleSolved;

  @override
  State<LessonWorksheetSection> createState() => _LessonWorksheetSectionState();
}

class _LessonWorksheetSectionState extends State<LessonWorksheetSection> {
  final Set<String> _shownHints = {};
  final Set<String> _shownSolutions = {};

  void _copyMarkdown(bool includeSolutions) {
    final md = widget.worksheet.toMarkdown(
      courseTitle: widget.courseTitle,
      lessonTitle: widget.lessonTitle,
      includeSolutions: includeSolutions,
    );
    Clipboard.setData(ClipboardData(text: md));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          includeSolutions
              ? 'Copied worksheet & worked solutions as Markdown'
              : 'Copied blank worksheet as Markdown',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = widget.worksheet;
    final solvedCount = ws.problems
        .where((p) => widget.solvedProblemIds.contains(p.problemId))
        .length;

    return Container(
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
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.assignment_outlined,
                          size: 20, color: context.brandAccent),
                      const SizedBox(width: 8),
                      Text(
                        ws.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$solvedCount / ${ws.problems.length} problems completed',
                    style: mathDbMonoStyle(
                      fontSize: 11,
                      color: context.secondaryTextColor,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _copyMarkdown(false),
                    icon: const Icon(Icons.content_copy_outlined, size: 15),
                    label: const Text('Copy worksheet'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _copyMarkdown(true),
                    icon: const Icon(Icons.fact_check_outlined, size: 15),
                    label: const Text('Copy solutions'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          LessonRichText(
            ws.instructions,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.secondaryTextColor,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < ws.problems.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _ProblemCard(
              index: i + 1,
              problem: ws.problems[i],
              isSolved: widget.solvedProblemIds
                  .contains(ws.problems[i].problemId),
              hintVisible: _shownHints.contains(ws.problems[i].problemId),
              solutionVisible:
                  _shownSolutions.contains(ws.problems[i].problemId),
              onToggleSolved: () =>
                  widget.onToggleSolved(ws.problems[i].problemId),
              onToggleHint: () {
                setState(() {
                  final id = ws.problems[i].problemId;
                  if (_shownHints.contains(id)) {
                    _shownHints.remove(id);
                  } else {
                    _shownHints.add(id);
                  }
                });
              },
              onToggleSolution: () {
                setState(() {
                  final id = ws.problems[i].problemId;
                  if (_shownSolutions.contains(id)) {
                    _shownSolutions.remove(id);
                  } else {
                    _shownSolutions.add(id);
                  }
                });
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _ProblemCard extends StatelessWidget {
  const _ProblemCard({
    required this.index,
    required this.problem,
    required this.isSolved,
    required this.hintVisible,
    required this.solutionVisible,
    required this.onToggleSolved,
    required this.onToggleHint,
    required this.onToggleSolution,
  });

  final int index;
  final WorksheetProblem problem;
  final bool isSolved;
  final bool hintVisible;
  final bool solutionVisible;
  final VoidCallback onToggleSolved;
  final VoidCallback onToggleHint;
  final VoidCallback onToggleSolution;

  Color _difficultyColor(BuildContext context) {
    final isDark = context.isDark;
    return switch (problem.difficulty) {
      'warm_up' => isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
      'core' => isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
      'stretch' => isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      _ => context.brandAccent,
    };
  }

  @override
  Widget build(BuildContext context) {
    final diffColor = _difficultyColor(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(
          color: isSolved
              ? diffColor.withValues(alpha: 0.55)
              : context.borderColor,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: isSolved,
                onChanged: (_) => onToggleSolved(),
                visualDensity: VisualDensity.compact,
              ),
              Text(
                'Problem $index',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: diffColor.withValues(alpha: context.isDark ? 0.18 : 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  WorksheetProblem.difficultyLabel(problem.difficulty)
                      .toUpperCase(),
                  style: mathDbMonoStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: diffColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: LessonRichText(
              problem.prompt,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                  ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              TextButton.icon(
                onPressed: onToggleHint,
                icon: Icon(
                  hintVisible
                      ? Icons.lightbulb
                      : Icons.lightbulb_outline,
                  size: 16,
                ),
                label: Text(hintVisible ? 'Hide hint' : 'Show hint'),
              ),
              FilledButton.tonalIcon(
                onPressed: onToggleSolution,
                icon: Icon(
                  solutionVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 16,
                ),
                label: Text(
                  solutionVisible
                      ? 'Hide answer & solution'
                      : 'Reveal answer & solution',
                ),
              ),
            ],
          ),
          if (hintVisible) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.brandAccent
                    .withValues(alpha: context.isDark ? 0.12 : 0.06),
                borderRadius: BorderRadius.circular(6),
              ),
              child: LessonRichText(
                'Hint: ${problem.hint}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      height: 1.45,
                    ),
              ),
            ),
          ],
          if (solutionVisible) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: diffColor.withValues(alpha: context.isDark ? 0.12 : 0.06),
                border: Border.all(color: diffColor.withValues(alpha: 0.35)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ANSWER',
                    style: mathDbMonoStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: diffColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  LessonRichText(
                    problem.answer,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'WORKED SOLUTION',
                    style: mathDbMonoStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: diffColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  LessonRichText(
                    problem.workedSolution,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          height: 1.55,
                          color: context.inkColor,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
