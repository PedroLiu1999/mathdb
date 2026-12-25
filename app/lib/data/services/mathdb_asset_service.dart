import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Stateless service for loading the bundled MathDB JSON dataset.
class MathDbAssetService {
  const MathDbAssetService({
    this.assetPath = 'assets/data/mathdb_bundle.json',
    this.injectedBundle,
  });

  final String assetPath;
  final Map<String, dynamic>? injectedBundle;

  Future<Map<String, dynamic>> loadBundle() async {
    if (injectedBundle != null) {
      return injectedBundle!;
    }
    final raw = await rootBundle.loadString(assetPath);
    return compute(_decodeJsonMap, raw);
  }
}

Map<String, dynamic> _decodeJsonMap(String raw) {
  return jsonDecode(raw) as Map<String, dynamic>;
}
