/// Canonical 12 MSC2020-aligned primary fields in MathDB.
class MathField {
  const MathField({
    required this.code,
    required this.name,
    required this.shortName,
  });

  final String code;
  final String name;
  final String shortName;

  static const List<MathField> all = [
    MathField(
      code: 'lo',
      name: 'Foundations, Mathematical Logic & Set Theory',
      shortName: 'Logic & Foundations',
    ),
    MathField(
      code: 'nt',
      name: 'Number Theory & Arithmetic Geometry',
      shortName: 'Number Theory',
    ),
    MathField(
      code: 'al',
      name: 'Algebra, Representation Theory & Category Theory',
      shortName: 'Algebra & Categories',
    ),
    MathField(
      code: 'ag',
      name: 'Algebraic & Complex Geometry',
      shortName: 'Algebraic Geometry',
    ),
    MathField(
      code: 'tp',
      name: 'Topology & Geometry',
      shortName: 'Topology & Geometry',
    ),
    MathField(
      code: 'an',
      name: 'Real, Complex, Harmonic & Functional Analysis',
      shortName: 'Analysis',
    ),
    MathField(
      code: 'de',
      name: 'Differential Equations & Dynamical Systems',
      shortName: 'Diff Eq & Dynamics',
    ),
    MathField(
      code: 'co',
      name: 'Combinatorics, Graph Theory & Discrete Mathematics',
      shortName: 'Combinatorics',
    ),
    MathField(
      code: 'pr',
      name: 'Probability, Stochastic Analysis & Statistics',
      shortName: 'Probability & Stats',
    ),
    MathField(
      code: 'cs',
      name: 'Theoretical Computer Science, Complexity & Information Theory',
      shortName: 'TCS & Complexity',
    ),
    MathField(
      code: 'mp',
      name: 'Mathematical Physics & Quantum Mathematics',
      shortName: 'Math Physics',
    ),
    MathField(
      code: 'ap',
      name: 'Applied Mathematics, Optimization, Numerical Analysis & Game Theory',
      shortName: 'Applied Math',
    ),
  ];

  static final Map<String, MathField> byName = {
    for (final f in all) f.name: f,
  };

  static final Map<String, MathField> byCode = {
    for (final f in all) f.code: f,
  };

  static String codeFor(String fieldName) => byName[fieldName]?.code ?? '??';
  static String shortNameFor(String fieldName) =>
      byName[fieldName]?.shortName ?? fieldName;
}

/// Ordered curriculum/research education ladder tiers.
const List<String> kEducationLevels = [
  'primary',
  'secondary',
  'undergraduate',
  'graduate',
  'research_frontier',
];

/// Canonical entry types.
const List<String> kEntryTypes = [
  'theory',
  'theorem',
  'conjecture',
  'hypothesis',
  'open_problem',
  'program',
  'principle',
  'axiom_system',
];

/// Canonical entry statuses.
const List<String> kEntryStatuses = [
  'open',
  'proved',
  'disproved',
  'independent',
  'partially_resolved',
  'foundational_framework',
  'conditional',
];

/// Canonical era tiers.
const List<String> kEraTiers = [
  'foundations',
  'classical',
  'modern_framework',
  'leading_open_question',
];
