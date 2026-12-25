import 'math_field.dart';

class MathBridge {
  const MathBridge({
    required this.bridgeId,
    required this.sourceEntryId,
    required this.targetEntryId,
    required this.sourceField,
    required this.targetField,
    required this.relationType,
    required this.mechanism,
    this.sourcePaperId,
    this.sourcePaperUrl,
    required this.origin,
  });

  factory MathBridge.fromJson(Map<String, dynamic> json) {
    return MathBridge(
      bridgeId: json['bridge_id'] as String,
      sourceEntryId: json['source_entry_id'] as String,
      targetEntryId: json['target_entry_id'] as String,
      sourceField: json['source_field'] as String,
      targetField: json['target_field'] as String,
      relationType: json['relation_type'] as String,
      mechanism: json['mechanism'] as String,
      sourcePaperId: json['source_paper_id'] as String?,
      sourcePaperUrl: json['source_paper_url'] as String?,
      origin: json['origin'] as String,
    );
  }

  final String bridgeId;
  final String sourceEntryId;
  final String targetEntryId;
  final String sourceField;
  final String targetField;
  final String relationType;
  final String mechanism;
  final String? sourcePaperId;
  final String? sourcePaperUrl;
  final String origin;

  String get sourceCode => MathField.codeFor(sourceField);
  String get targetCode => MathField.codeFor(targetField);
}

class BridgeFilter {
  const BridgeFilter({
    this.query = '',
    this.fieldA,
    this.fieldB,
    this.origin,
    this.relationType,
  });

  final String query;
  final String? fieldA;
  final String? fieldB;
  final String? origin;
  final String? relationType;

  bool get isEmpty =>
      query.trim().isEmpty &&
      fieldA == null &&
      fieldB == null &&
      origin == null &&
      relationType == null;

  BridgeFilter copyWith({
    String? query,
    String? Function()? fieldA,
    String? Function()? fieldB,
    String? Function()? origin,
    String? Function()? relationType,
  }) {
    return BridgeFilter(
      query: query ?? this.query,
      fieldA: fieldA != null ? fieldA() : this.fieldA,
      fieldB: fieldB != null ? fieldB() : this.fieldB,
      origin: origin != null ? origin() : this.origin,
      relationType: relationType != null ? relationType() : this.relationType,
    );
  }
}

class BridgeMatrixData {
  const BridgeMatrixData({
    required this.fields,
    required this.counts,
    required this.maxCount,
    required this.connectedPairs,
    required this.totalPairs,
    required this.connectedComponents,
  });

  final List<MathField> fields;
  final Map<String, int> counts; // key: "codeA|codeB" sorted
  final int maxCount;
  final int connectedPairs;
  final int totalPairs;
  final int connectedComponents;

  static String pairKey(String codeA, String codeB) {
    return codeA.compareTo(codeB) <= 0 ? '$codeA|$codeB' : '$codeB|$codeA';
  }

  int countBetween(String codeA, String codeB) {
    if (codeA == codeB) return 0;
    return counts[pairKey(codeA, codeB)] ?? 0;
  }
}
