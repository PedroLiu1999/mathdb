import 'package:flutter/foundation.dart';

import '../../../../data/repositories/mathdb_repository.dart';
import '../../../../domain/models/math_bridge.dart';
import '../../../../domain/models/math_entry.dart';

class EntriesViewModel extends ChangeNotifier {
  EntriesViewModel({required this._repository}) {
    _results = _repository.searchEntries(_filter);
    if (_results.isNotEmpty) {
      _selectedEntry = _results.first;
    }
  }

  final MathDbRepository _repository;

  EntryFilter _filter = const EntryFilter();
  EntryFilter get filter => _filter;

  List<MathEntry> _results = const [];
  List<MathEntry> get results => _results;

  MathEntry? _selectedEntry;
  MathEntry? get selectedEntry => _selectedEntry;

  MathDbRepository get repository => _repository;

  void updateQuery(String query) {
    _filter = _filter.copyWith(query: query);
    _recompute();
  }

  void setPrimaryField(String? value) {
    _filter = _filter.copyWith(primaryField: () => value);
    _recompute();
  }

  void setEntryType(String? value) {
    _filter = _filter.copyWith(entryType: () => value);
    _recompute();
  }

  void setStatus(String? value) {
    _filter = _filter.copyWith(status: () => value);
    _recompute();
  }

  void setEducationLevel(String? value) {
    _filter = _filter.copyWith(educationLevel: () => value);
    _recompute();
  }

  void setEraTier(String? value) {
    _filter = _filter.copyWith(eraTier: () => value);
    _recompute();
  }

  void clearFilters() {
    _filter = const EntryFilter();
    _recompute();
  }

  void applyFilter(EntryFilter filter) {
    _filter = filter;
    _recompute();
  }

  void selectEntry(MathEntry entry) {
    _selectedEntry = entry;
    notifyListeners();
  }

  void _recompute() {
    _results = _repository.searchEntries(_filter);
    if (_results.isEmpty) {
      _selectedEntry = null;
    } else if (_selectedEntry == null ||
        !_results.any((e) => e.entryId == _selectedEntry!.entryId)) {
      _selectedEntry = _results.first;
    }
    notifyListeners();
  }

  List<MathBridge> bridgesFor(String entryId) =>
      _repository.getEntryBridges(entryId);

  List<EntryRelation> outgoingFor(String entryId) =>
      _repository.getOutgoingRelations(entryId);

  List<EntryRelation> incomingFor(String entryId) =>
      _repository.getIncomingRelations(entryId);

  List<PrimaryReference> referencesFor(String entryId) =>
      _repository.getEntryReferences(entryId);

  List<ProvenanceExcerpt> sourcesFor(String entryId) =>
      _repository.getEntrySources(entryId);

  String entryName(String entryId) =>
      _repository.getEntry(entryId)?.name ?? entryId;
}
