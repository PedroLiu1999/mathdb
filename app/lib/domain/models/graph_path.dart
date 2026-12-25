import 'math_entry.dart';

class GraphPathHop {
  const GraphPathHop({
    required this.entry,
    this.edgeKind,
    this.edgeLabel,
    this.mechanism,
  });

  final MathEntry entry;
  final String? edgeKind; // 'bridge' | 'relation' | null (for start node)
  final String? edgeLabel;
  final String? mechanism;
}

class GraphPath {
  const GraphPath({required this.hops});

  final List<GraphPathHop> hops;

  int get hopCount => hops.isEmpty ? 0 : hops.length - 1;
}
