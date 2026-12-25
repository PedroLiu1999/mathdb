class DatabaseStats {
  const DatabaseStats({
    required this.entryCount,
    required this.bridgeCount,
    required this.resolvedRelationCount,
    required this.referenceCount,
    required this.sourceExcerptCount,
    required this.paperCount,
    required this.byField,
    required this.byType,
    required this.byStatus,
    required this.byEducationLevel,
    required this.byEraTier,
    required this.bridgesByOrigin,
    this.courseCount = 0,
    this.lessonCount = 0,
    this.worksheetProblemCount = 0,
  });

  final int entryCount;
  final int bridgeCount;
  final int resolvedRelationCount;
  final int referenceCount;
  final int sourceExcerptCount;
  final int paperCount;
  final Map<String, int> byField;
  final Map<String, int> byType;
  final Map<String, int> byStatus;
  final Map<String, int> byEducationLevel;
  final Map<String, int> byEraTier;
  final Map<String, int> bridgesByOrigin;
  final int courseCount;
  final int lessonCount;
  final int worksheetProblemCount;
}
