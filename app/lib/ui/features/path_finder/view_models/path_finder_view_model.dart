import 'package:flutter/foundation.dart';

import '../../../../data/repositories/mathdb_repository.dart';
import '../../../../domain/models/graph_path.dart';
import '../../../../domain/models/math_entry.dart';

class PathPreset {
  const PathPreset({
    required this.label,
    required this.startId,
    required this.targetId,
  });

  final String label;
  final String startId;
  final String targetId;
}

class PathFinderViewModel extends ChangeNotifier {
  PathFinderViewModel({required MathDbRepository repository})
      : _repository = repository {
    final defaultStart =
        repository.getEntry('lo-godel-second-incompleteness-theorem');
    final defaultTarget =
        repository.getEntry('mp-quantum-geometric-langlands-conjecture');
    if (defaultStart != null && defaultTarget != null) {
      _startEntry = defaultStart;
      _targetEntry = defaultTarget;
      _computePath();
    }
  }

  final MathDbRepository _repository;

  static const List<PathPreset> presets = [
    PathPreset(
      label: 'Gödel → Quantum Geometric Langlands',
      startId: 'lo-godel-second-incompleteness-theorem',
      targetId: 'mp-quantum-geometric-langlands-conjecture',
    ),
    PathPreset(
      label: 'BSD → Homological Mirror Symmetry',
      startId: 'nt-birch-and-swinnerton-dyer-conjecture',
      targetId: 'ag-homological-mirror-symmetry-conjecture',
    ),
    PathPreset(
      label: 'Connes Embedding → Yang-Mills Mass Gap',
      startId: 'an-connes-embedding-problem',
      targetId: 'mp-yang-mills-mass-gap-problem',
    ),
  ];

  MathEntry? _startEntry;
  MathEntry? get startEntry => _startEntry;

  MathEntry? _targetEntry;
  MathEntry? get targetEntry => _targetEntry;

  GraphPath? _path;
  GraphPath? get path => _path;

  bool _searched = false;
  bool get searched => _searched;

  List<MathEntry> get allEntries => _repository.allEntries;

  void setStart(String entryId) {
    _startEntry = _repository.getEntry(entryId);
    _computePath();
    notifyListeners();
  }

  void setTarget(String entryId) {
    _targetEntry = _repository.getEntry(entryId);
    _computePath();
    notifyListeners();
  }

  void swap() {
    final tmp = _startEntry;
    _startEntry = _targetEntry;
    _targetEntry = tmp;
    _computePath();
    notifyListeners();
  }

  void applyPreset(PathPreset preset) {
    _startEntry = _repository.getEntry(preset.startId);
    _targetEntry = _repository.getEntry(preset.targetId);
    _computePath();
    notifyListeners();
  }

  List<MathEntry> searchOptions(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return _repository.allEntries.take(25).toList(growable: false);
    }
    return _repository
        .searchEntries(EntryFilter(query: trimmed))
        .take(25)
        .toList(growable: false);
  }

  void _computePath() {
    if (_startEntry == null || _targetEntry == null) {
      _path = null;
      _searched = false;
      return;
    }
    _searched = true;
    _path = _repository.findShortestPath(
      _startEntry!.entryId,
      _targetEntry!.entryId,
    );
  }
}
