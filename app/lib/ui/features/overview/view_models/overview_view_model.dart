import 'package:flutter/foundation.dart';

import '../../../../data/repositories/mathdb_repository.dart';
import '../../../../domain/models/database_stats.dart';
import '../../../../domain/models/math_bridge.dart';

class OverviewViewModel extends ChangeNotifier {
  OverviewViewModel({required this._repository});

  final MathDbRepository _repository;

  DatabaseStats get stats => _repository.getStats();

  List<MathBridge> get featuredBridges {
    return _repository
        .searchBridges(const BridgeFilter(origin: 'curated'))
        .take(6)
        .toList(growable: false);
  }

  String entryName(String entryId) =>
      _repository.getEntry(entryId)?.name ?? entryId;
}
