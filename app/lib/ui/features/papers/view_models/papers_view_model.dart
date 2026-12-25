import 'package:flutter/foundation.dart';

import '../../../../data/repositories/mathdb_repository.dart';
import '../../../../domain/models/math_entry.dart';
import '../../../../domain/models/source_paper.dart';

class PapersViewModel extends ChangeNotifier {
  PapersViewModel({required this._repository}) {
    _results = _repository.searchPapers();
  }

  final MathDbRepository _repository;

  String _query = '';
  String get query => _query;

  String? _primaryField;
  String? get primaryField => _primaryField;

  List<SourcePaper> _results = const [];
  List<SourcePaper> get results => _results;

  final Set<String> _expandedPaperIds = {};
  bool isExpanded(String paperId) => _expandedPaperIds.contains(paperId);

  void toggleExpanded(String paperId) {
    if (!_expandedPaperIds.remove(paperId)) {
      _expandedPaperIds.add(paperId);
    }
    notifyListeners();
  }

  void updateQuery(String query) {
    _query = query;
    _recompute();
  }

  void setPrimaryField(String? field) {
    _primaryField = field;
    _recompute();
  }

  void clearFilters() {
    _query = '';
    _primaryField = null;
    _recompute();
  }

  List<MathEntry> entriesFor(String paperId) =>
      _repository.getPaperEntries(paperId);

  void _recompute() {
    _results = _repository.searchPapers(
      query: _query,
      primaryField: _primaryField,
    );
    notifyListeners();
  }
}
