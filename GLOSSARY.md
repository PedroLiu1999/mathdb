# MathDB

MathDB is a literature-grounded knowledge base of mathematical concepts connected by cross-field bridges and guided study experiences.

## Language

### Knowledge Graph

**Entry**:
A single provenance-verified mathematical theory, theorem, conjecture, hypothesis, open problem, program, principle, or axiom system grounded in a Source Paper.
_Avoid_: Record, node, topic card, article

**Bridge**:
A directed link connecting two Entries in different MSC2020 primary fields, capturing the mathematical mechanism that joins them.
_Avoid_: Edge, link, connection, cross-reference

**Source Paper**:
An open-access publication retrieved from arXiv or OpenAlex from which Entries and curated Bridges are extracted and deterministically verified.
_Avoid_: Document, PDF, citation, reference

**EducationLevel**:
The 5-tier curriculum or research placement assigned to an Entry: `primary`, `secondary`, `undergraduate`, `graduate`, or `research_frontier`.
_Avoid_: Difficulty, grade, CourseLevel

### Curriculum & Learning

**Course**:
A curated, ordered sequence of Lessons focused on a single mathematical field or cross-field ladder at a specific CourseLevel, anchored to verified Entries, Bridges, and Source Papers.
_Avoid_: Module, syllabus, playlist, track

**Lesson**:
An individual guided learning unit inside a Course combining motivation, a concrete common example, an illustration, explanatory narrative, graph anchors, and a full worksheet.
_Avoid_: Chapter, unit, page, lecture

**Track**:
An optional grouping label shared by related Courses across increasing levels so learners can follow a progression on a theme.
_Avoid_: Curriculum, program, series

**CourseLevel**:
The 4-tier learner-facing level of a Course: `foundations`, `undergraduate`, `graduate`, or `research_frontier`.
_Avoid_: EducationLevel, difficulty, tier

**Illustration**:
A declarative structured diagram specification paired with a caption that visualizes a Lesson's core intuition, flow, or relationship.
_Avoid_: Image, graphic, figure, chart

**Worksheet**:
A per-Lesson set of scaffolded practice problems spanning `warm_up`, `core`, and `stretch` tiers, accompanied by hints, concise answers, and step-by-step worked solutions.
_Avoid_: Quiz, exam, homework, checkpoint, problem set

**WorksheetProblem**:
A single scaffolded exercise inside a Worksheet with a difficulty tier, prompt, hint, concise answer, and full worked solution.
_Avoid_: Question, item, checkpoint, task

**StudyPath**:
A dynamically generated, prerequisite-ordered sequence of Entries (with connecting Bridges and references) built on demand when a learner chooses any topic or subfield to study.
_Avoid_: Course, roadmap, shortest path
