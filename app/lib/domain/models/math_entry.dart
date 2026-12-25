import 'math_field.dart';

class MathEntry {
  const MathEntry({
    required this.entryId,
    required this.name,
    required this.entryType,
    required this.status,
    required this.eraTier,
    required this.educationLevel,
    required this.primaryField,
    required this.statementSummary,
    this.yearFormulated,
    this.resolutionDetails,
    this.sourcePaperId,
    this.sourcePaperUrl,
    this.aliases = const [],
    this.subfields = const [],
    this.msc2020Codes = const [],
    this.originators = const [],
  });

  factory MathEntry.fromJson(Map<String, dynamic> json) {
    return MathEntry(
      entryId: json['entry_id'] as String,
      name: json['name'] as String,
      entryType: json['entry_type'] as String,
      status: json['status'] as String,
      eraTier: json['era_tier'] as String,
      educationLevel: json['education_level'] as String,
      primaryField: json['primary_field'] as String,
      statementSummary: json['statement_summary'] as String,
      yearFormulated: json['year_formulated'] as int?,
      resolutionDetails: json['resolution_details'] as String?,
      sourcePaperId: json['source_paper_id'] as String?,
      sourcePaperUrl: json['source_paper_url'] as String?,
      aliases: _stringList(json['aliases']),
      subfields: _stringList(json['subfields']),
      msc2020Codes: _stringList(json['msc2020_codes']),
      originators: _stringList(json['originators']),
    );
  }

  final String entryId;
  final String name;
  final String entryType;
  final String status;
  final String eraTier;
  final String educationLevel;
  final String primaryField;
  final String statementSummary;
  final int? yearFormulated;
  final String? resolutionDetails;
  final String? sourcePaperId;
  final String? sourcePaperUrl;
  final List<String> aliases;
  final List<String> subfields;
  final List<String> msc2020Codes;
  final List<String> originators;

  String get fieldCode => MathField.codeFor(primaryField);
}

class PrimaryReference {
  const PrimaryReference({
    required this.entryId,
    required this.citationText,
    this.authors,
    this.year,
    this.title,
    this.doiOrArxiv,
    this.role,
  });

  factory PrimaryReference.fromJson(Map<String, dynamic> json) {
    return PrimaryReference(
      entryId: json['entry_id'] as String,
      citationText: json['citation_text'] as String,
      authors: json['authors'] as String?,
      year: json['year'] as int?,
      title: json['title'] as String?,
      doiOrArxiv: json['doi_or_arxiv'] as String?,
      role: json['role'] as String?,
    );
  }

  final String entryId;
  final String citationText;
  final String? authors;
  final int? year;
  final String? title;
  final String? doiOrArxiv;
  final String? role;
}

class ProvenanceExcerpt {
  const ProvenanceExcerpt({
    required this.entryId,
    this.paperId,
    this.pageNumber,
    this.sourceType,
    this.targetText,
  });

  factory ProvenanceExcerpt.fromJson(Map<String, dynamic> json) {
    return ProvenanceExcerpt(
      entryId: json['entry_id'] as String,
      paperId: json['paper_id'] as String?,
      pageNumber: json['page_number'] as int?,
      sourceType: json['source_type'] as String?,
      targetText: json['target_text'] as String?,
    );
  }

  final String entryId;
  final String? paperId;
  final int? pageNumber;
  final String? sourceType;
  final String? targetText;
}

class EntryRelation {
  const EntryRelation({
    required this.sourceEntryId,
    required this.targetEntryId,
    required this.targetName,
    required this.resolutionMethod,
  });

  factory EntryRelation.fromJson(Map<String, dynamic> json) {
    return EntryRelation(
      sourceEntryId: json['source_entry_id'] as String,
      targetEntryId: json['target_entry_id'] as String,
      targetName: json['target_name'] as String,
      resolutionMethod: json['resolution_method'] as String,
    );
  }

  final String sourceEntryId;
  final String targetEntryId;
  final String targetName;
  final String resolutionMethod;
}

class EntryFilter {
  const EntryFilter({
    this.query = '',
    this.primaryField,
    this.entryType,
    this.status,
    this.educationLevel,
    this.eraTier,
  });

  final String query;
  final String? primaryField;
  final String? entryType;
  final String? status;
  final String? educationLevel;
  final String? eraTier;

  bool get isEmpty =>
      query.trim().isEmpty &&
      primaryField == null &&
      entryType == null &&
      status == null &&
      educationLevel == null &&
      eraTier == null;

  EntryFilter copyWith({
    String? query,
    String? Function()? primaryField,
    String? Function()? entryType,
    String? Function()? status,
    String? Function()? educationLevel,
    String? Function()? eraTier,
  }) {
    return EntryFilter(
      query: query ?? this.query,
      primaryField: primaryField != null ? primaryField() : this.primaryField,
      entryType: entryType != null ? entryType() : this.entryType,
      status: status != null ? status() : this.status,
      educationLevel:
          educationLevel != null ? educationLevel() : this.educationLevel,
      eraTier: eraTier != null ? eraTier() : this.eraTier,
    );
  }
}

List<String> _stringList(dynamic value) {
  if (value is List) {
    return value.map((e) => e.toString()).toList(growable: false);
  }
  return const [];
}
