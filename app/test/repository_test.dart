import 'package:flutter_test/flutter_test.dart';
import 'package:mathdb_app/data/repositories/mathdb_repository.dart';
import 'package:mathdb_app/data/services/mathdb_asset_service.dart';
import 'package:mathdb_app/domain/models/math_bridge.dart';
import 'package:mathdb_app/domain/models/math_entry.dart';

Map<String, dynamic> buildTestBundle() => {
      'entries': [
        {
          'entry_id': 'lo-godel-second-incompleteness-theorem',
          'name': "Gödel's Second Incompleteness Theorem",
          'entry_type': 'theorem',
          'status': 'proved',
          'era_tier': 'foundations',
          'education_level': 'undergraduate',
          'primary_field': 'Foundations, Mathematical Logic & Set Theory',
          'statement_summary':
              'No consistent recursively axiomatizable theory capable of arithmetic can prove its own consistency.',
          'year_formulated': 1931,
          'resolution_details': 'Proved by Kurt Gödel in 1931.',
          'source_paper_id': '2006.01614',
          'source_paper_url': 'https://arxiv.org/abs/2006.01614',
          'aliases': ['G2'],
          'subfields': ['Proof Theory'],
          'msc2020_codes': ['03F40'],
          'originators': ['Kurt Gödel'],
        },
        {
          'entry_id': 'nt-classical-langlands-program',
          'name': 'Classical Langlands Program',
          'entry_type': 'program',
          'status': 'partially_resolved',
          'era_tier': 'modern_framework',
          'education_level': 'research_frontier',
          'primary_field': 'Number Theory & Arithmetic Geometry',
          'statement_summary':
              'Connects Galois representations and automorphic representations across arithmetic and analysis.',
          'year_formulated': 1967,
          'resolution_details': null,
          'source_paper_id': '1812.05203',
          'source_paper_url': 'https://arxiv.org/abs/1812.05203',
          'aliases': ['Langlands Correspondence'],
          'subfields': ['Automorphic Forms'],
          'msc2020_codes': ['11F70'],
          'originators': ['Robert Langlands'],
        },
        {
          'entry_id': 'ag-homological-mirror-symmetry-conjecture',
          'name': 'Homological Mirror Symmetry Conjecture',
          'entry_type': 'conjecture',
          'status': 'open',
          'era_tier': 'leading_open_question',
          'education_level': 'research_frontier',
          'primary_field': 'Algebraic & Complex Geometry',
          'statement_summary':
              'Equivalence between the Fukaya category of a symplectic manifold and derived category of coherent sheaves on its mirror.',
          'year_formulated': 1994,
          'resolution_details': null,
          'source_paper_id': '1812.05203',
          'source_paper_url': 'https://arxiv.org/abs/1812.05203',
          'aliases': ['HMS'],
          'subfields': ['Mirror Symmetry'],
          'msc2020_codes': ['14J33'],
          'originators': ['Maxim Kontsevich'],
        },
      ],
      'bridges': [
        {
          'bridge_id': 'br-test-001',
          'source_entry_id': 'nt-classical-langlands-program',
          'target_entry_id': 'ag-homological-mirror-symmetry-conjecture',
          'source_field': 'Number Theory & Arithmetic Geometry',
          'target_field': 'Algebraic & Complex Geometry',
          'relation_type': 'dual_to',
          'mechanism':
              'Geometric Langlands arises as a form of homological mirror symmetry on Hitchin moduli spaces.',
          'source_paper_id': '1812.05203',
          'source_paper_url': 'https://arxiv.org/abs/1812.05203',
          'origin': 'curated',
        },
      ],
      'relations': [
        {
          'source_entry_id': 'lo-godel-second-incompleteness-theorem',
          'target_entry_id': 'nt-classical-langlands-program',
          'target_name': 'Classical Langlands Program',
          'resolution_method': 'exact',
        },
      ],
      'papers': [
        {
          'paper_id': '1812.05203',
          'title': 'Langlands and Mirror Symmetry Survey',
          'authors': ['Author One'],
          'year': 2018,
          'primary_field': 'Algebraic & Complex Geometry',
          'arxiv_id': '1812.05203',
          'doi': null,
          'openalex_id': null,
          'url': 'https://arxiv.org/abs/1812.05203',
          'license': 'CC-BY-4.0',
          'entry_count': 2,
        },
      ],
      'references': [
        {
          'entry_id': 'lo-godel-second-incompleteness-theorem',
          'citation_text': 'Gödel, K. (1931). Über formal unentscheidbare Sätze.',
          'authors': 'Kurt Gödel',
          'year': 1931,
          'title': 'Über formal unentscheidbare Sätze',
          'doi_or_arxiv': null,
          'role': 'origin',
        },
      ],
      'sources': [
        {
          'entry_id': 'lo-godel-second-incompleteness-theorem',
          'paper_id': '2006.01614',
          'page_number': 2,
          'source_type': 'pdf_text',
          'target_text': 'Gödel proved his second incompleteness theorem in 1931.',
        },
      ],
      'courses': [
        {
          'course_id': 'crs-test-foundations',
          'title': 'Foundations of Proof & Symmetry',
          'subtitle': 'From incompleteness to mirror duality',
          'description':
              'A guided test course exploring logic, Langlands, and mirror symmetry.',
          'primary_field': 'Cross-Field',
          'course_level': 'foundations',
          'track': 'Cross-Field Ladders',
          'estimated_hours': 2.0,
          'prerequisites_summary': 'Curiosity about mathematical proofs.',
          'prerequisite_course_ids': [],
          'learning_outcomes': [
            'Explain self-reference in arithmetic.',
            'Outline how duality connects algebra and geometry.',
            'Recognize cross-field mathematical bridges.',
          ],
          'lessons': [
            {
              'lesson_id': 'lsn-test-godel',
              'course_id': 'crs-test-foundations',
              'order_index': 1,
              'title': 'Limits of Self-Proof',
              'summary': 'Why rich axiom systems cannot prove their own consistency.',
              'estimated_minutes': 30,
              'learning_objectives': [
                'Distinguish truth from provability.',
                'Read a simple diagonalization argument.',
              ],
              'motivation':
                  'At the dawn of the 20th century, Hilbert dreamed of a single complete axiom system for all mathematics. Gödel showed that any system strong enough for arithmetic must leave some truths unprovable.',
              'common_example': {
                'title': 'The Liar Sentence',
                'setup': 'Consider the sentence: "This statement cannot be proved."',
                'steps': [
                  'If the sentence is false, it can be proved — a contradiction.',
                  'If the sentence is true, it cannot be proved inside the system.',
                  'Gödel encoded this idea using prime numbers.',
                ],
                'takeaway': 'Self-reference separates truth from formal provability.',
              },
              'illustration': {
                'title': 'Proof Ladder',
                'caption': 'From axioms to arithmetic to incompleteness.',
                'diagram_type': 'step_ladder',
                'nodes': [
                  {'id': 'a', 'label': 'Axioms', 'sublabel': 'Rules', 'highlight': false},
                  {'id': 'b', 'label': 'Arithmetic', 'sublabel': 'Numbers', 'highlight': false},
                  {'id': 'c', 'label': 'Gödel G2', 'sublabel': 'Limits', 'highlight': true},
                ],
                'edges': [
                  {'from': 'a', 'to': 'b'},
                  {'from': 'b', 'to': 'c'},
                ],
              },
              'body_markdown':
                  'In 1931 Kurt Gödel showed that any consistent, recursively axiomatizable theory capable of expressing basic arithmetic contains statements it cannot prove, including its own consistency.',
              'entry_ids': ['lo-godel-second-incompleteness-theorem'],
              'bridge_ids': ['br-test-001'],
              'paper_ids': ['1812.05203'],
              'worksheet': {
                'title': 'Worksheet: Limits of Proof',
                'instructions': 'Work through each problem before revealing the solution.',
                'problems': [
                  {
                    'problem_id': 'prb-test-1',
                    'difficulty': 'warm_up',
                    'prompt': 'Can a consistent system prove a false statement?',
                    'hint': 'Recall the definition of consistency.',
                    'answer': 'No.',
                    'worked_solution': 'By definition, a consistent system cannot derive both P and not-P.',
                  },
                  {
                    'problem_id': 'prb-test-2',
                    'difficulty': 'core',
                    'prompt': 'If sentence G says "G is not provable" and the system is sound, is G true?',
                    'hint': 'Assume G is false and look for a contradiction.',
                    'answer': 'Yes, G is true and unprovable.',
                    'worked_solution': 'If G were false, G would be provable, contradicting soundness. Hence G is true and unprovable.',
                  },
                  {
                    'problem_id': 'prb-test-3',
                    'difficulty': 'stretch',
                    'prompt': 'Why does adding G as an axiom not eliminate incompleteness?',
                    'hint': 'Apply Gödel to the enlarged system.',
                    'answer': 'A new unprovable sentence appears.',
                    'worked_solution': 'The enlarged system remains recursively axiomatizable and strong enough for arithmetic, so Gödel applies again.',
                  },
                ],
              },
            },
          ],
        },
      ],
    };

void main() {
  late MathDbRepository repo;

  setUp(() async {
    repo = MathDbRepository(
      assetService: MathDbAssetService(injectedBundle: buildTestBundle()),
    );
    await repo.load();
  });

  test('computes database stats accurately', () {
    final stats = repo.getStats();
    expect(stats.entryCount, 3);
    expect(stats.bridgeCount, 1);
    expect(stats.resolvedRelationCount, 1);
    expect(stats.referenceCount, 1);
    expect(stats.sourceExcerptCount, 1);
    expect(stats.paperCount, 1);
    expect(stats.byEducationLevel['undergraduate'], 1);
    expect(stats.byEducationLevel['research_frontier'], 2);
  });

  test('ranks search results and applies facet filters', () {
    final hits = repo.searchEntries(const EntryFilter(query: 'mirror'));
    expect(hits.map((e) => e.entryId), [
      'ag-homological-mirror-symmetry-conjecture',
    ]);

    final openOnly = repo.searchEntries(const EntryFilter(status: 'open'));
    expect(openOnly.length, 1);
    expect(openOnly.first.entryId, 'ag-homological-mirror-symmetry-conjecture');
  });

  test('builds 12x12 bridge matrix and filters by domain pair', () {
    final matrix = repo.getBridgeMatrix();
    expect(matrix.connectedPairs, 1);
    expect(matrix.countBetween('nt', 'ag'), 1);
    expect(matrix.countBetween('ag', 'nt'), 1);
    expect(matrix.countBetween('lo', 'nt'), 0);

    final filtered = repo.searchBridges(
      const BridgeFilter(
        fieldA: 'Number Theory & Arithmetic Geometry',
        fieldB: 'Algebraic & Complex Geometry',
      ),
    );
    expect(filtered.length, 1);
    expect(filtered.first.bridgeId, 'br-test-001');
  });

  test('finds shortest BFS path across relations and bridges', () {
    final path = repo.findShortestPath(
      'lo-godel-second-incompleteness-theorem',
      'ag-homological-mirror-symmetry-conjecture',
    );
    expect(path, isNotNull);
    expect(path!.hopCount, 2);
    expect(path.hops.map((h) => h.entry.entryId), [
      'lo-godel-second-incompleteness-theorem',
      'nt-classical-langlands-program',
      'ag-homological-mirror-symmetry-conjecture',
    ]);
    expect(path.hops[1].edgeKind, 'relation');
    expect(path.hops[2].edgeKind, 'bridge');
  });

  test('loads courses and generates dynamic study path', () {
    final stats = repo.getStats();
    expect(stats.courseCount, 1);
    expect(stats.lessonCount, 1);
    expect(stats.worksheetProblemCount, 3);

    final courses = repo.filterCourses(courseLevel: 'foundations');
    expect(courses.length, 1);
    expect(
      repo.getCoursesForEntry('lo-godel-second-incompleteness-theorem').length,
      1,
    );

    final studyPath = repo.generateStudyPath(
      targetQueryOrEntryId: 'ag-homological-mirror-symmetry-conjecture',
      startingLevel: 'undergraduate',
    );
    expect(studyPath, isNotNull);
    expect(studyPath!.steps.length, 3);
    expect(studyPath.steps.first.entryId, 'lo-godel-second-incompleteness-theorem');
    expect(studyPath.steps.last.entryId, 'ag-homological-mirror-symmetry-conjecture');
  });
}
