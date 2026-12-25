class MathCourse {
  const MathCourse({
    required this.courseId,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.primaryField,
    required this.courseLevel,
    required this.track,
    required this.estimatedHours,
    required this.prerequisitesSummary,
    required this.prerequisiteCourseIds,
    required this.learningOutcomes,
    required this.lessons,
  });

  final String courseId;
  final String title;
  final String subtitle;
  final String description;
  final String primaryField;
  final String courseLevel;
  final String track;
  final double estimatedHours;
  final String prerequisitesSummary;
  final List<String> prerequisiteCourseIds;
  final List<String> learningOutcomes;
  final List<MathLesson> lessons;

  int get lessonCount => lessons.length;
  int get problemCount =>
      lessons.fold(0, (sum, l) => sum + l.worksheet.problems.length);

  bool get isCrossField => primaryField == 'Cross-Field';

  static String levelLabel(String level) => switch (level) {
        'foundations' => 'Foundations',
        'undergraduate' => 'Undergraduate',
        'graduate' => 'Graduate',
        'research_frontier' => 'Research Frontier',
        _ => level,
      };

  static int levelRank(String level) => switch (level) {
        'foundations' => 0,
        'undergraduate' => 1,
        'graduate' => 2,
        'research_frontier' => 3,
        _ => 9,
      };

  factory MathCourse.fromJson(Map<String, dynamic> json) {
    final rawLessons = (json['lessons'] as List<dynamic>? ?? const []);
    final lessons = rawLessons
        .map((e) => MathLesson.fromJson(e as Map<String, dynamic>))
        .toList(growable: false)
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return MathCourse(
      courseId: json['course_id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      description: json['description'] as String,
      primaryField: json['primary_field'] as String,
      courseLevel: json['course_level'] as String,
      track: json['track'] as String,
      estimatedHours: (json['estimated_hours'] as num).toDouble(),
      prerequisitesSummary: json['prerequisites_summary'] as String,
      prerequisiteCourseIds:
          (json['prerequisite_course_ids'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(growable: false),
      learningOutcomes:
          (json['learning_outcomes'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(growable: false),
      lessons: lessons,
    );
  }
}

class MathLesson {
  const MathLesson({
    required this.lessonId,
    required this.courseId,
    required this.orderIndex,
    required this.title,
    required this.summary,
    required this.estimatedMinutes,
    required this.learningObjectives,
    required this.motivation,
    required this.commonExample,
    required this.illustration,
    required this.bodyMarkdown,
    required this.worksheet,
    required this.entryIds,
    required this.bridgeIds,
    required this.paperIds,
  });

  final String lessonId;
  final String courseId;
  final int orderIndex;
  final String title;
  final String summary;
  final int estimatedMinutes;
  final List<String> learningObjectives;
  final String motivation;
  final LessonExample commonExample;
  final LessonIllustration illustration;
  final String bodyMarkdown;
  final LessonWorksheet worksheet;
  final List<String> entryIds;
  final List<String> bridgeIds;
  final List<String> paperIds;

  factory MathLesson.fromJson(Map<String, dynamic> json) {
    return MathLesson(
      lessonId: json['lesson_id'] as String,
      courseId: json['course_id'] as String? ?? '',
      orderIndex: (json['order_index'] as num).toInt(),
      title: json['title'] as String,
      summary: json['summary'] as String,
      estimatedMinutes: (json['estimated_minutes'] as num).toInt(),
      learningObjectives:
          (json['learning_objectives'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(growable: false),
      motivation: json['motivation'] as String,
      commonExample: LessonExample.fromJson(
        json['common_example'] as Map<String, dynamic>,
      ),
      illustration: LessonIllustration.fromJson(
        json['illustration'] as Map<String, dynamic>,
      ),
      bodyMarkdown: json['body_markdown'] as String,
      worksheet: LessonWorksheet.fromJson(
        json['worksheet'] as Map<String, dynamic>,
      ),
      entryIds: (json['entry_ids'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      bridgeIds: (json['bridge_ids'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      paperIds: (json['paper_ids'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
    );
  }
}

class LessonExample {
  const LessonExample({
    required this.title,
    required this.setup,
    required this.steps,
    required this.takeaway,
  });

  final String title;
  final String setup;
  final List<String> steps;
  final String takeaway;

  factory LessonExample.fromJson(Map<String, dynamic> json) {
    return LessonExample(
      title: json['title'] as String,
      setup: json['setup'] as String,
      steps: (json['steps'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      takeaway: json['takeaway'] as String,
    );
  }
}

class LessonIllustration {
  const LessonIllustration({
    required this.title,
    required this.caption,
    required this.diagramType,
    this.nodes = const [],
    this.edges = const [],
    this.points = const [],
    this.series = const [],
    this.annotations = const [],
  });

  final String title;
  final String caption;
  final String diagramType;
  final List<IllustrationNode> nodes;
  final List<IllustrationEdge> edges;
  final List<IllustrationPoint> points;
  final List<IllustrationSeries> series;
  final List<String> annotations;

  factory LessonIllustration.fromJson(Map<String, dynamic> json) {
    return LessonIllustration(
      title: json['title'] as String,
      caption: json['caption'] as String,
      diagramType: json['diagram_type'] as String,
      nodes: (json['nodes'] as List<dynamic>? ?? const [])
          .map((e) => IllustrationNode.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      edges: (json['edges'] as List<dynamic>? ?? const [])
          .map((e) => IllustrationEdge.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      points: (json['points'] as List<dynamic>? ?? const [])
          .map((e) => IllustrationPoint.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      series: (json['series'] as List<dynamic>? ?? const [])
          .map((e) => IllustrationSeries.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      annotations: (json['annotations'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
    );
  }
}

class IllustrationNode {
  const IllustrationNode({
    required this.id,
    required this.label,
    this.sublabel,
    this.tier,
    this.x,
    this.y,
    this.highlight = false,
  });

  final String id;
  final String label;
  final String? sublabel;
  final int? tier;
  final double? x;
  final double? y;
  final bool highlight;

  factory IllustrationNode.fromJson(Map<String, dynamic> json) {
    return IllustrationNode(
      id: json['id'] as String,
      label: json['label'] as String,
      sublabel: json['sublabel'] as String?,
      tier: (json['tier'] as num?)?.toInt(),
      x: (json['x'] as num?)?.toDouble(),
      y: (json['y'] as num?)?.toDouble(),
      highlight: json['highlight'] as bool? ?? false,
    );
  }
}

class IllustrationEdge {
  const IllustrationEdge({
    required this.from,
    required this.to,
    this.label,
    this.style = 'solid',
  });

  final String from;
  final String to;
  final String? label;
  final String style;

  factory IllustrationEdge.fromJson(Map<String, dynamic> json) {
    return IllustrationEdge(
      from: json['from'] as String,
      to: json['to'] as String,
      label: json['label'] as String?,
      style: json['style'] as String? ?? 'solid',
    );
  }
}

class IllustrationPoint {
  const IllustrationPoint({
    required this.x,
    this.y,
    required this.label,
    this.highlight = false,
  });

  final double x;
  final double? y;
  final String label;
  final bool highlight;

  factory IllustrationPoint.fromJson(Map<String, dynamic> json) {
    return IllustrationPoint(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num?)?.toDouble(),
      label: json['label'] as String,
      highlight: json['highlight'] as bool? ?? false,
    );
  }
}

class IllustrationSeries {
  const IllustrationSeries({
    required this.label,
    required this.points,
  });

  final String label;
  final List<(double, double)> points;

  factory IllustrationSeries.fromJson(Map<String, dynamic> json) {
    final rawPts = (json['points'] as List<dynamic>? ?? const []);
    final pts = <(double, double)>[];
    for (final p in rawPts) {
      if (p is List && p.length >= 2) {
        pts.add(((p[0] as num).toDouble(), (p[1] as num).toDouble()));
      }
    }
    return IllustrationSeries(
      label: json['label'] as String,
      points: pts,
    );
  }
}

class LessonWorksheet {
  const LessonWorksheet({
    required this.title,
    required this.instructions,
    required this.problems,
  });

  final String title;
  final String instructions;
  final List<WorksheetProblem> problems;

  factory LessonWorksheet.fromJson(Map<String, dynamic> json) {
    return LessonWorksheet(
      title: json['title'] as String,
      instructions: json['instructions'] as String,
      problems: (json['problems'] as List<dynamic>? ?? const [])
          .map((e) => WorksheetProblem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  String toMarkdown({
    required String courseTitle,
    required String lessonTitle,
    required bool includeSolutions,
  }) {
    final buf = StringBuffer()
      ..writeln('# $title')
      ..writeln('*$courseTitle: $lessonTitle*')
      ..writeln()
      ..writeln(instructions)
      ..writeln();
    for (var i = 0; i < problems.length; i++) {
      final p = problems[i];
      buf
        ..writeln('## Problem ${i + 1} [${WorksheetProblem.difficultyLabel(p.difficulty)}]')
        ..writeln(p.prompt)
        ..writeln()
        ..writeln('> **Hint:** ${p.hint}')
        ..writeln();
      if (includeSolutions) {
        buf
          ..writeln('**Answer:** ${p.answer}')
          ..writeln()
          ..writeln('**Worked Solution:**')
          ..writeln(p.workedSolution)
          ..writeln();
      }
    }
    return buf.toString().trimRight();
  }
}

class WorksheetProblem {
  const WorksheetProblem({
    required this.problemId,
    required this.difficulty,
    required this.prompt,
    required this.hint,
    required this.answer,
    required this.workedSolution,
  });

  final String problemId;
  final String difficulty;
  final String prompt;
  final String hint;
  final String answer;
  final String workedSolution;

  static String difficultyLabel(String diff) => switch (diff) {
        'warm_up' => 'Warm-up',
        'core' => 'Core',
        'stretch' => 'Stretch',
        _ => diff,
      };

  factory WorksheetProblem.fromJson(Map<String, dynamic> json) {
    return WorksheetProblem(
      problemId: json['problem_id'] as String,
      difficulty: json['difficulty'] as String,
      prompt: json['prompt'] as String,
      hint: json['hint'] as String,
      answer: json['answer'] as String,
      workedSolution: json['worked_solution'] as String,
    );
  }
}

class StudyPath {
  const StudyPath({
    required this.targetEntryId,
    required this.targetName,
    required this.startingLevel,
    required this.steps,
    required this.relatedCourses,
  });

  final String targetEntryId;
  final String targetName;
  final String startingLevel;
  final List<StudyPathStep> steps;
  final List<MathCourse> relatedCourses;
}

class StudyPathStep {
  const StudyPathStep({
    required this.stepNumber,
    required this.entryId,
    required this.name,
    required this.primaryField,
    required this.educationLevel,
    required this.eraTier,
    this.yearFormulated,
    required this.statementSummary,
    required this.connectionKind,
    this.mechanism,
    this.sourcePaperId,
    this.sourcePaperUrl,
  });

  final int stepNumber;
  final String entryId;
  final String name;
  final String primaryField;
  final String educationLevel;
  final String eraTier;
  final int? yearFormulated;
  final String statementSummary;
  final String connectionKind;
  final String? mechanism;
  final String? sourcePaperId;
  final String? sourcePaperUrl;
}
