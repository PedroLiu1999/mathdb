import 'package:flutter/foundation.dart';

import '../../../../data/repositories/mathdb_repository.dart';
import '../../../../domain/models/math_bridge.dart';

class BridgesViewModel extends ChangeNotifier {
  BridgesViewModel({required this._repository}) {
    _results = _repository.searchBridges(_filter);
  }

  final MathDbRepository _repository;

  BridgeFilter _filter = const BridgeFilter();
  BridgeFilter get filter => _filter;

  List<MathBridge> _results = const [];
  List<MathBridge> get results => _results;

  BridgeMatrixData get matrix => _repository.getBridgeMatrix();

  List<String> get relationTypes => _repository.availableRelationTypes;

  void updateQuery(String query) {
    _filter = _filter.copyWith(query: query);
    _recompute();
  }

  void setOrigin(String? origin) {
    _filter = _filter.copyWith(origin: () => origin);
    _recompute();
  }

  void setRelationType(String? relationType) {
    _filter = _filter.copyWith(relationType: () => relationType);
    _recompute();
  }

  void toggleFieldPair(String fieldA, String fieldB) {
    if ((_filter.fieldA == fieldA && _filter.fieldB == fieldB) ||
        (_filter.fieldA == fieldB && _filter.fieldB == fieldA)) {
      _filter = _filter.copyWith(fieldA: () => null, fieldB: () => null);
    } else {
      _filter = _filter.copyWith(fieldA: () => fieldA, fieldB: () => fieldB);
    }
    _recompute();
  }

  void clearPair() {
    _filter = _filter.copyWith(fieldA: () => null, fieldB: () => null);
    _recompute();
  }

  void clearFilters() {
    _filter = const BridgeFilter();
    _recompute();
  }

  String entryName(String entryId) =>
      _repository.getEntry(entryId)?.name ?? entryId;

  void _recompute() {
    _results = _repository.searchBridges(_filter);
    notifyListeners();
  }
}
