class SourcePaper {
  const SourcePaper({
    required this.paperId,
    required this.title,
    this.authors = const [],
    this.year,
    required this.primaryField,
    this.arxivId,
    this.doi,
    this.openalexId,
    this.url,
    this.license,
    required this.entryCount,
  });

  factory SourcePaper.fromJson(Map<String, dynamic> json) {
    final authorsRaw = json['authors'];
    return SourcePaper(
      paperId: json['paper_id'] as String,
      title: (json['title'] as String?) ?? json['paper_id'] as String,
      authors: authorsRaw is List
          ? authorsRaw.map((e) => e.toString()).toList(growable: false)
          : const [],
      year: json['year'] as int?,
      primaryField: (json['primary_field'] as String?) ?? 'Unknown',
      arxivId: json['arxiv_id'] as String?,
      doi: json['doi'] as String?,
      openalexId: json['openalex_id'] as String?,
      url: json['url'] as String?,
      license: json['license'] as String?,
      entryCount: (json['entry_count'] as int?) ?? 0,
    );
  }

  final String paperId;
  final String title;
  final List<String> authors;
  final int? year;
  final String primaryField;
  final String? arxivId;
  final String? doi;
  final String? openalexId;
  final String? url;
  final String? license;
  final int entryCount;
}
