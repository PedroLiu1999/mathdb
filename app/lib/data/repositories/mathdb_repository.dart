import 'dart:collection';

import '../../domain/models/database_stats.dart';
import '../../domain/models/graph_path.dart';
import '../../domain/models/math_bridge.dart';
import '../../domain/models/math_course.dart';
import '../../domain/models/math_entry.dart';
import '../../domain/models/math_field.dart';
import '../../domain/models/source_paper.dart';
import '../services/mathdb_asset_service.dart';

/// Single source of truth repository over the indexed MathDB dataset.
class MathDbRepository {
  MathDbRepository({required this._assetService});

  final MathDbAssetService _assetService;

  bool _loaded = false;
  bool get isLoaded => _loaded;

  List<MathEntry> _entries = const [];
  List<MathBridge> _bridges = const [];
  List<SourcePaper> _papers = const [];
  List<MathCourse> _courses = const [];
  int _resolvedRelationCount = 0;
  int _referenceCount = 0;
  int _sourceExcerptCount = 0;
  int _lessonCount = 0;
  int _worksheetProblemCount = 0;

  final Map<String, MathEntry> _entriesById = {};
  final Map<String, SourcePaper> _papersById = {};
  final Map<String, MathCourse> _coursesById = {};
  final Map<String, MathLesson> _lessonsById = {};
  final Map<String, List<MathCourse>> _coursesByEntryId = {};
  final Map<String, String> _courseSearchBlob = {};
  final Map<String, List<MathBridge>> _bridgesByEntryId = {};
  final Map<String, List<EntryRelation>> _outgoingRelationsByEntryId = {};
  final Map<String, List<EntryRelation>> _incomingRelationsByEntryId = {};
  final Map<String, List<PrimaryReference>> _referencesByEntryId = {};
  final Map<String, List<ProvenanceExcerpt>> _sourcesByEntryId = {};
  final Map<String, List<MathEntry>> _entriesByPaperId = {};

  final Map<String, _GraphAdjacency> _adj = {};
  final Map<String, String> _entrySearchBlob = {};
  final Map<String, String> _bridgeSearchBlob = {};

  DatabaseStats? _cachedStats;
  BridgeMatrixData? _cachedMatrix;

  List<MathEntry> get allEntries => _entries;
  List<MathBridge> get allBridges => _bridges;
  List<SourcePaper> get allPapers => _papers;
  List<MathCourse> get allCourses => _courses;

  List<String> get availableRelationTypes {
    final set = <String>{for (final b in _bridges) b.relationType};
    final list = set.toList()..sort();
    return list;
  }

  Future<void> load() async {
    if (_loaded) return;
    final bundle = await _assetService.loadBundle();

    final rawEntries = (bundle['entries'] as List<dynamic>? ?? const []);
    final rawBridges = (bundle['bridges'] as List<dynamic>? ?? const []);
    final rawRelations = (bundle['relations'] as List<dynamic>? ?? const []);
    final rawPapers = (bundle['papers'] as List<dynamic>? ?? const []);
    final rawReferences = (bundle['references'] as List<dynamic>? ?? const []);
    final rawSources = (bundle['sources'] as List<dynamic>? ?? const []);
    final rawCourses = (bundle['courses'] as List<dynamic>? ?? const []);

    _courses = rawCourses
        .map((e) => MathCourse.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _lessonCount = 0;
    _worksheetProblemCount = 0;
    for (final course in _courses) {
      _coursesById[course.courseId] = course;
      final lessonBlobParts = <String>[];
      for (final lesson in course.lessons) {
        _lessonCount++;
        _worksheetProblemCount += lesson.worksheet.problems.length;
        _lessonsById[lesson.lessonId] = lesson;
        lessonBlobParts.add(lesson.title);
        lessonBlobParts.add(lesson.summary);
        for (final eid in lesson.entryIds) {
          final list = _coursesByEntryId.putIfAbsent(eid, () => []);
          if (!list.any((c) => c.courseId == course.courseId)) {
            list.add(course);
          }
        }
      }
      _courseSearchBlob[course.courseId] = [
        course.courseId,
        course.title,
        course.subtitle,
        course.description,
        course.primaryField,
        course.courseLevel,
        course.track,
        lessonBlobParts.join(' '),
      ].join(' ').toLowerCase();
    }

    _entries = rawEntries
        .map((e) => MathEntry.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _bridges = rawBridges
        .map((e) => MathBridge.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _papers = rawPapers
        .map((e) => SourcePaper.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);

    for (final entry in _entries) {
      _entriesById[entry.entryId] = entry;
      _entrySearchBlob[entry.entryId] = [
        entry.name,
        entry.entryId,
        entry.aliases.join(' '),
        entry.primaryField,
        entry.educationLevel,
        entry.subfields.join(' '),
        entry.msc2020Codes.join(' '),
        entry.originators.join(' '),
        entry.statementSummary,
        entry.resolutionDetails ?? '',
      ].join(' ').toLowerCase();

      if (entry.sourcePaperId != null) {
        _entriesByPaperId
            .putIfAbsent(entry.sourcePaperId!, () => [])
            .add(entry);
      }
    }

    for (final paper in _papers) {
      _papersById[paper.paperId] = paper;
    }

    for (final bridge in _bridges) {
      _bridgesByEntryId
          .putIfAbsent(bridge.sourceEntryId, () => [])
          .add(bridge);
      _bridgesByEntryId
          .putIfAbsent(bridge.targetEntryId, () => [])
          .add(bridge);

      final srcName = _entriesById[bridge.sourceEntryId]?.name ?? '';
      final tgtName = _entriesById[bridge.targetEntryId]?.name ?? '';
      _bridgeSearchBlob[bridge.bridgeId] = [
        bridge.bridgeId,
        srcName,
        tgtName,
        bridge.sourceEntryId,
        bridge.targetEntryId,
        bridge.sourceField,
        bridge.targetField,
        bridge.relationType,
        bridge.mechanism,
        bridge.origin,
      ].join(' ').toLowerCase();

      final edgeLabel = 'bridge:${bridge.origin}:${bridge.relationType}';
      _addEdge(
        bridge.sourceEntryId,
        bridge.targetEntryId,
        kind: 'bridge',
        label: edgeLabel,
        mechanism: bridge.mechanism,
      );
      _addEdge(
        bridge.targetEntryId,
        bridge.sourceEntryId,
        kind: 'bridge',
        label: edgeLabel,
        mechanism: bridge.mechanism,
      );
    }

    _resolvedRelationCount = rawRelations.length;
    for (final raw in rawRelations) {
      final rel = EntryRelation.fromJson(raw as Map<String, dynamic>);
      _outgoingRelationsByEntryId
          .putIfAbsent(rel.sourceEntryId, () => [])
          .add(rel);
      _incomingRelationsByEntryId
          .putIfAbsent(rel.targetEntryId, () => [])
          .add(rel);

      final edgeLabel = 'relation:${rel.resolutionMethod}';
      _addEdge(
        rel.sourceEntryId,
        rel.targetEntryId,
        kind: 'relation',
        label: edgeLabel,
      );
      _addEdge(
        rel.targetEntryId,
        rel.sourceEntryId,
        kind: 'relation',
        label: edgeLabel,
      );
    }

    _referenceCount = rawReferences.length;
    for (final raw in rawReferences) {
      final ref = PrimaryReference.fromJson(raw as Map<String, dynamic>);
      _referencesByEntryId.putIfAbsent(ref.entryId, () => []).add(ref);
    }

    _sourceExcerptCount = rawSources.length;
    for (final raw in rawSources) {
      final src = ProvenanceExcerpt.fromJson(raw as Map<String, dynamic>);
      _sourcesByEntryId.putIfAbsent(src.entryId, () => []).add(src);
      final pid = src.paperId;
      final entry = _entriesById[src.entryId];
      if (pid != null && entry != null) {
        final list = _entriesByPaperId.putIfAbsent(pid, () => []);
        if (!list.any((e) => e.entryId == entry.entryId)) {
          list.add(entry);
        }
      }
    }

    _loaded = true;
  }

  void _addEdge(
    String from,
    String to, {
    required String kind,
    required String label,
    String? mechanism,
  }) {
    final adj = _adj.putIfAbsent(from, _GraphAdjacency.new);
    adj.edges.add(
      _GraphEdge(
        neighborId: to,
        kind: kind,
        label: label,
        mechanism: mechanism,
      ),
    );
  }

  MathEntry? getEntry(String id) => _entriesById[id];
  SourcePaper? getPaper(String id) => _papersById[id];
  MathCourse? getCourse(String id) => _coursesById[id];
  MathLesson? getLesson(String id) => _lessonsById[id];

  List<MathCourse> getCoursesForEntry(String entryId) =>
      _coursesByEntryId[entryId] ?? const [];

  List<MathCourse> filterCourses({
    String query = '',
    String? primaryField,
    String? courseLevel,
    String? track,
  }) {
    final tokens = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList(growable: false);

    return _courses.where((c) {
      if (primaryField != null && c.primaryField != primaryField) return false;
      if (courseLevel != null && c.courseLevel != courseLevel) return false;
      if (track != null && c.track != track) return false;
      if (tokens.isEmpty) return true;
      final blob = _courseSearchBlob[c.courseId] ?? '';
      return tokens.every(blob.contains);
    }).toList(growable: false);
  }

  List<MathBridge> getEntryBridges(String entryId) =>
      _bridgesByEntryId[entryId] ?? const [];

  List<EntryRelation> getOutgoingRelations(String entryId) =>
      _outgoingRelationsByEntryId[entryId] ?? const [];

  List<EntryRelation> getIncomingRelations(String entryId) =>
      _incomingRelationsByEntryId[entryId] ?? const [];

  List<PrimaryReference> getEntryReferences(String entryId) =>
      _referencesByEntryId[entryId] ?? const [];

  List<ProvenanceExcerpt> getEntrySources(String entryId) =>
      _sourcesByEntryId[entryId] ?? const [];

  List<MathEntry> getPaperEntries(String paperId) {
    final items = List<MathEntry>.from(_entriesByPaperId[paperId] ?? const []);
    items.sort((a, b) => a.name.compareTo(b.name));
    return items;
  }

  DatabaseStats getStats() {
    if (_cachedStats != null) return _cachedStats!;

    final byField = <String, int>{};
    final byType = <String, int>{};
    final byStatus = <String, int>{};
    final byLevel = <String, int>{};
    final byEra = <String, int>{};
    final bridgesByOrigin = <String, int>{};

    for (final e in _entries) {
      byField[e.primaryField] = (byField[e.primaryField] ?? 0) + 1;
      byType[e.entryType] = (byType[e.entryType] ?? 0) + 1;
      byStatus[e.status] = (byStatus[e.status] ?? 0) + 1;
      byLevel[e.educationLevel] = (byLevel[e.educationLevel] ?? 0) + 1;
      byEra[e.eraTier] = (byEra[e.eraTier] ?? 0) + 1;
    }

    for (final b in _bridges) {
      bridgesByOrigin[b.origin] = (bridgesByOrigin[b.origin] ?? 0) + 1;
    }

    _cachedStats = DatabaseStats(
      entryCount: _entries.length,
      bridgeCount: _bridges.length,
      resolvedRelationCount: _resolvedRelationCount,
      referenceCount: _referenceCount,
      sourceExcerptCount: _sourceExcerptCount,
      paperCount: _papers.length,
      byField: byField,
      byType: byType,
      byStatus: byStatus,
      byEducationLevel: byLevel,
      byEraTier: byEra,
      bridgesByOrigin: bridgesByOrigin,
      courseCount: _courses.length,
      lessonCount: _lessonCount,
      worksheetProblemCount: _worksheetProblemCount,
    );
    return _cachedStats!;
  }

  List<MathEntry> searchEntries(EntryFilter filter) {
    final tokens = filter.query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList(growable: false);

    final scored = <(MathEntry, int)>[];
    for (final entry in _entries) {
      if (filter.primaryField != null &&
          entry.primaryField != filter.primaryField) {
        continue;
      }
      if (filter.entryType != null && entry.entryType != filter.entryType) {
        continue;
      }
      if (filter.status != null && entry.status != filter.status) {
        continue;
      }
      if (filter.educationLevel != null &&
          entry.educationLevel != filter.educationLevel) {
        continue;
      }
      if (filter.eraTier != null && entry.eraTier != filter.eraTier) {
        continue;
      }

      if (tokens.isEmpty) {
        scored.add((entry, 0));
        continue;
      }

      final blob = _entrySearchBlob[entry.entryId] ?? '';
      var matchedAll = true;
      for (final token in tokens) {
        if (!blob.contains(token)) {
          matchedAll = false;
          break;
        }
      }
      if (!matchedAll) continue;

      final lowerName = entry.name.toLowerCase();
      final lowerId = entry.entryId.toLowerCase();
      final joinedQuery = tokens.join(' ');
      var score = 0;
      if (lowerName == joinedQuery || lowerId == joinedQuery) {
        score += 100;
      } else if (lowerName.contains(joinedQuery)) {
        score += 45;
      }
      for (final token in tokens) {
        if (lowerName.contains(token)) score += 20;
        if (lowerId.contains(token)) score += 10;
        if (entry.aliases.any((a) => a.toLowerCase().contains(token))) {
          score += 15;
        }
        if (entry.originators.any((o) => o.toLowerCase().contains(token))) {
          score += 8;
        }
      }
      scored.add((entry, score));
    }

    if (tokens.isEmpty) {
      scored.sort((a, b) => a.$1.name.compareTo(b.$1.name));
    } else {
      scored.sort((a, b) {
        final cmp = b.$2.compareTo(a.$2);
        return cmp != 0 ? cmp : a.$1.name.compareTo(b.$1.name);
      });
    }

    return scored.map((pair) => pair.$1).toList(growable: false);
  }

  List<MathBridge> searchBridges(BridgeFilter filter) {
    final tokens = filter.query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList(growable: false);

    final results = <MathBridge>[];
    for (final bridge in _bridges) {
      if (filter.origin != null && bridge.origin != filter.origin) continue;
      if (filter.relationType != null &&
          bridge.relationType != filter.relationType) {
        continue;
      }

      if (filter.fieldA != null && filter.fieldB != null) {
        final matchesExactPair =
            (bridge.sourceField == filter.fieldA &&
                    bridge.targetField == filter.fieldB) ||
                (bridge.sourceField == filter.fieldB &&
                    bridge.targetField == filter.fieldA);
        if (!matchesExactPair) continue;
      } else if (filter.fieldA != null) {
        if (bridge.sourceField != filter.fieldA &&
            bridge.targetField != filter.fieldA) {
          continue;
        }
      }

      if (tokens.isNotEmpty) {
        final blob = _bridgeSearchBlob[bridge.bridgeId] ?? '';
        var ok = true;
        for (final token in tokens) {
          if (!blob.contains(token)) {
            ok = false;
            break;
          }
        }
        if (!ok) continue;
      }

      results.add(bridge);
    }
    return results;
  }

  BridgeMatrixData getBridgeMatrix() {
    if (_cachedMatrix != null) return _cachedMatrix!;

    final counts = <String, int>{};
    final adj = <String, Set<String>>{
      for (final f in MathField.all) f.code: <String>{},
    };
    var maxCount = 0;

    for (final b in _bridges) {
      final ca = b.sourceCode;
      final cb = b.targetCode;
      if (ca == cb || ca == '??' || cb == '??') continue;
      final key = BridgeMatrixData.pairKey(ca, cb);
      final next = (counts[key] ?? 0) + 1;
      counts[key] = next;
      if (next > maxCount) maxCount = next;
      adj[ca]?.add(cb);
      adj[cb]?.add(ca);
    }

    final seen = <String>{};
    var components = 0;
    for (final f in MathField.all) {
      if (seen.contains(f.code)) continue;
      components++;
      final q = Queue<String>()..add(f.code);
      seen.add(f.code);
      while (q.isNotEmpty) {
        final u = q.removeFirst();
        for (final v in adj[u] ?? const <String>{}) {
          if (seen.add(v)) {
            q.add(v);
          }
        }
      }
    }

    _cachedMatrix = BridgeMatrixData(
      fields: MathField.all,
      counts: counts,
      maxCount: maxCount,
      connectedPairs: counts.length,
      totalPairs: (MathField.all.length * (MathField.all.length - 1)) ~/ 2,
      connectedComponents: components,
    );
    return _cachedMatrix!;
  }

  GraphPath? findShortestPath(String startId, String goalId) {
    if (!_entriesById.containsKey(startId) ||
        !_entriesById.containsKey(goalId)) {
      return null;
    }
    if (startId == goalId) {
      return GraphPath(hops: [GraphPathHop(entry: _entriesById[startId]!)]);
    }

    final q = Queue<String>()..add(startId);
    final parent = <String, (String?, _GraphEdge?)>{
      startId: (null, null),
    };

    var found = false;
    while (q.isNotEmpty) {
      final u = q.removeFirst();
      if (u == goalId) {
        found = true;
        break;
      }
      final edges = _adj[u]?.edges ?? const <_GraphEdge>[];
      for (final edge in edges) {
        if (!parent.containsKey(edge.neighborId) &&
            _entriesById.containsKey(edge.neighborId)) {
          parent[edge.neighborId] = (u, edge);
          q.add(edge.neighborId);
        }
      }
    }

    if (!found) return null;

    final reversed = <GraphPathHop>[];
    String? cur = goalId;
    while (cur != null) {
      final info = parent[cur]!;
      final edge = info.$2;
      reversed.add(
        GraphPathHop(
          entry: _entriesById[cur]!,
          edgeKind: edge?.kind,
          edgeLabel: edge?.label,
          mechanism: edge?.mechanism,
        ),
      );
      cur = info.$1;
    }

    return GraphPath(hops: reversed.reversed.toList(growable: false));
  }

  StudyPath? generateStudyPath({
    required String targetQueryOrEntryId,
    String startingLevel = 'undergraduate',
    int maxSteps = 7,
  }) {
    final q = targetQueryOrEntryId.trim();
    if (q.isEmpty) return null;

    var target = _entriesById[q];
    if (target == null) {
      final matches = searchEntries(EntryFilter(query: q));
      if (matches.isNotEmpty) {
        target = matches.first;
      }
    }
    if (target == null) return null;

    const eduRank = <String, int>{
      'primary': 0,
      'secondary': 1,
      'undergraduate': 2,
      'graduate': 3,
      'research_frontier': 4,
    };
    const eraRank = <String, int>{
      'foundations': 0,
      'classical': 1,
      'modern_framework': 2,
      'leading_open_question': 3,
    };

    final targetId = target.entryId;
    final dist = <String, int>{targetId: 0};
    final viaEdge = <String, _GraphEdge>{};
    final queue = Queue<String>()..add(targetId);

    while (queue.isNotEmpty) {
      final u = queue.removeFirst();
      if ((dist[u] ?? 0) >= 2) continue;
      final edges = _adj[u]?.edges ?? const [];
      for (final edge in edges) {
        final v = edge.neighborId;
        if (!_entriesById.containsKey(v) || dist.containsKey(v)) continue;
        dist[v] = (dist[u] ?? 0) + 1;
        viaEdge[v] = edge;
        queue.add(v);
      }
    }

    final startRank = eduRank[startingLevel] ?? 2;
    final targetRank = eduRank[target.educationLevel] ?? 3;
    final candidates = dist.keys.where((id) => id != targetId).toList();

    int edgePriority(_GraphEdge? edge) {
      if (edge == null) return 3;
      if (edge.label.startsWith('bridge:curated')) return 0;
      if (edge.kind == 'bridge') return 1;
      return 2;
    }

    candidates.sort((a, b) {
      final ea = _entriesById[a]!;
      final eb = _entriesById[b]!;
      final pa = edgePriority(viaEdge[a]);
      final pb = edgePriority(viaEdge[b]);
      if (pa != pb) return pa.compareTo(pb);
      final da = dist[a] ?? 9;
      final db = dist[b] ?? 9;
      if (da != db) return da.compareTo(db);
      final la = eduRank[ea.educationLevel] ?? 3;
      final lb = eduRank[eb.educationLevel] ?? 3;
      if (la != lb) return la.compareTo(lb);
      final ga = (la - (startRank < targetRank ? startRank : targetRank)).abs();
      final gb = (lb - (startRank < targetRank ? startRank : targetRank)).abs();
      if (ga != gb) return ga.compareTo(gb);
      final eraA = eraRank[ea.eraTier] ?? 2;
      final eraB = eraRank[eb.eraTier] ?? 2;
      if (eraA != eraB) return eraA.compareTo(eraB);
      return (ea.yearFormulated ?? 9999).compareTo(eb.yearFormulated ?? 9999);
    });

    final selected = <String>[
      targetId,
      ...candidates.take((maxSteps - 1).clamp(0, 12)),
    ];

    selected.sort((a, b) {
      if (a == targetId) return 1;
      if (b == targetId) return -1;
      final ea = _entriesById[a]!;
      final eb = _entriesById[b]!;
      final la = eduRank[ea.educationLevel] ?? 3;
      final lb = eduRank[eb.educationLevel] ?? 3;
      if (la != lb) return la.compareTo(lb);
      final eraA = eraRank[ea.eraTier] ?? 2;
      final eraB = eraRank[eb.eraTier] ?? 2;
      if (eraA != eraB) return eraA.compareTo(eraB);
      final ya = ea.yearFormulated ?? 9999;
      final yb = eb.yearFormulated ?? 9999;
      if (ya != yb) return ya.compareTo(yb);
      return a.compareTo(b);
    });

    final steps = <StudyPathStep>[];
    for (var i = 0; i < selected.length; i++) {
      final eid = selected[i];
      final entry = _entriesById[eid]!;
      final edge = viaEdge[eid];
      steps.add(
        StudyPathStep(
          stepNumber: i + 1,
          entryId: eid,
          name: entry.name,
          primaryField: entry.primaryField,
          educationLevel: entry.educationLevel,
          eraTier: entry.eraTier,
          yearFormulated: entry.yearFormulated,
          statementSummary: entry.statementSummary,
          connectionKind: eid == targetId ? 'target' : (edge?.label ?? 'relation'),
          mechanism: edge?.mechanism,
          sourcePaperId: entry.sourcePaperId,
          sourcePaperUrl: entry.sourcePaperUrl,
        ),
      );
    }

    final relatedCourses = <MathCourse>[];
    final seenCourse = <String>{};
    for (final eid in selected) {
      for (final c in getCoursesForEntry(eid)) {
        if (seenCourse.add(c.courseId)) relatedCourses.add(c);
      }
    }
    if (relatedCourses.isEmpty) {
      for (final c in _courses) {
        if (c.primaryField == target.primaryField || c.isCrossField) {
          if (seenCourse.add(c.courseId)) relatedCourses.add(c);
        }
      }
    }

    return StudyPath(
      targetEntryId: targetId,
      targetName: target.name,
      startingLevel: startingLevel,
      steps: steps,
      relatedCourses: relatedCourses.take(4).toList(growable: false),
    );
  }

  List<SourcePaper> searchPapers({String query = '', String? primaryField}) {
    final tokens = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList(growable: false);

    return _papers.where((paper) {
      if (primaryField != null && paper.primaryField != primaryField) {
        return false;
      }
      if (tokens.isEmpty) return true;
      final blob = [
        paper.paperId,
        paper.title,
        paper.authors.join(' '),
        paper.primaryField,
        paper.arxivId ?? '',
        paper.doi ?? '',
        paper.year?.toString() ?? '',
      ].join(' ').toLowerCase();
      return tokens.every(blob.contains);
    }).toList(growable: false);
  }
}

class _GraphAdjacency {
  final List<_GraphEdge> edges = [];
}

class _GraphEdge {
  const _GraphEdge({
    required this.neighborId,
    required this.kind,
    required this.label,
    this.mechanism,
  });

  final String neighborId;
  final String kind;
  final String label;
  final String? mechanism;
}
