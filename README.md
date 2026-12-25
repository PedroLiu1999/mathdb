<p align="left">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo/masters/mathdb-horizontal-on-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="assets/logo/masters/mathdb-horizontal-color.svg" />
    <img alt="MathDB" src="assets/logo/masters/mathdb-horizontal-color.svg" width="320" />
  </picture>
</p>

# MathDB: Literature-Grounded Mathematics Knowledge Base & Cross-Field Bridge Graph

A structured, queryable database of **1,852 deduplicated mathematical theories, theorems, conjectures, hypotheses, open problems, programs, principles, and axiom systems** (**1,876 raw records**, **3,054 primary references**) compiled from **90 open-access papers** across **12 MSC2020-aligned domains**, spanning **primary school → secondary → undergraduate → graduate → research frontier**, and linked by **327 cross-field and vertical ladder bridges**.

Every entry and curated bridge is grounded in downloaded open-access full-text papers retrieved via **arXiv** and **OpenAlex** (`scientific-literature` plugin) and **100.0% deterministically verified** (`verify_provenance.py`, 0 rejected) with normalized `[0, 1]` PDF bounding-box coordinates (`box` / `rects`).

## Key Stats

- **Deduplicated Entries:** 1,852 (1,876 raw, 100.0% verified, 0 rejected)
- **Primary References:** 3,054
- **Source Papers:** 90 (arXiv & OpenAlex open access)
- **Relations Resolved:** 3,986 / 4,388 (90.8% via `exact`, `paren_stripped`, `acronym`, `token_match`)
- **Bridges:** 327 (`curated`: 222 [100.0% verified], `resolved_relation`: 53, `shared_reference`: 52)
- **Guided Courses:** 28 courses (24 across all 12 fields + 4 cross-field vertical ladders), **116 lessons** (each with motivation, common example, declarative illustration, guided explanation, and graph anchors), **348 scaffolded worksheet problems** with hints, answers, and step-by-step worked solutions
- **Education Levels:** `primary` (10), `secondary` (27), `undergraduate` (85), `graduate` (1,356), `research_frontier` (374)

## Directory Layout

- `schema.json`: JSON Schema (draft 2020-12) for MathDB entries.
- `bridges_schema.json`: JSON Schema (draft 2020-12) for cross-field & vertical ladder bridges.
- `curated_dataset.json`: Deduplicated entry catalog (`{status, answer}`) with verified PDF bounding boxes.
- `bridges.json`: Cross-field & vertical ladder bridges with verified PDF bounding boxes.
- `courses_schema.json`: JSON Schema (draft 2020-12) for guided courses, lessons, illustrations, and worksheets.
- `courses/`: Modular per-field (`lo.json` to `ap.json`) and cross-field ladder (`ladders.json`) course sources.
- `courses.json`: Merged, validated 28-course catalog (116 lessons, 348 worksheet problems).
- `exports/COURSES.md`: Course catalog table and Mermaid prerequisite progression graph.
- `GLOSSARY.md` & `docs/adr/`: Canonical domain terminology and architecture decision records.
- `curation_outputs_merged.json`: Un-deduplicated merge of all 90 per-paper outputs.
- `curation_outputs/`: Per-paper verified JSON arrays, `bridges_*.json` cluster files, and `*.verification_report.json` files.
- `mathdb.sqlite`: Normalized SQLite database (`source_papers`, `entries`, `entry_sources`, `primary_references`, `entry_relations`, `bridges`, `domain_bridge_matrix`, `entries_fts`, `bridges_fts`, `courses`, `lessons`, `lesson_entries`, `lesson_bridges`, `courses_fts`).
- `exports/mathdb.csv`, `exports/mathdb.jsonl`, `exports/SUMMARY.md`: Entry exports and summary report.
- `exports/bridges.csv`, `exports/BRIDGES.md`: Bridge exports and Mermaid cross-domain graph.
- `exports/VERIFICATION_REPORT.md`: Full deterministic provenance verification report across all 90 papers and 6 bridge files.
- `scripts/build_db.py`: Deterministic validator, deduplicator, 4-stage relation resolver, bridge materializer, SQLite builder, and exporter.
- `scripts/query_db.py`: CLI for search, filtering, `--level`, bridge browsing, matrix view, neighbor inspection, BFS shortest-path queries, courses, worksheets, and study paths.
- `scripts/run_verification.py`: Parallel runner for `verify_provenance.py`.
- `assets/logo/`: Brand identity (**Bridge M**), with vector masters (`masters/`), light/dark/monochrome & web-icon exports (`dist/`), presentation deck (`presentation/`), and [`BRAND-GUIDELINES.md`](assets/logo/BRAND-GUIDELINES.md).
- `paper_ids.txt` & `data/search/paper_registry.json`: Full 90-paper manifest (downloaded PDFs under `data/downloads/` are git-ignored for copyright/size hygiene and can be re-fetched via these IDs).

## Usage

### Rebuild the Database & Exports
```bash
python3 scripts/build_db.py
```

### Query Entries & Cross-Field Bridges
```bash
# Summary & graph stats
python3 scripts/query_db.py --stats

# Filter by education level (primary | secondary | undergraduate | graduate | research_frontier)
python3 scripts/query_db.py --level primary
python3 scripts/query_db.py --level secondary --limit 15
python3 scripts/query_db.py --level undergraduate --limit 15

# 12x12 cross-domain bridge matrix
python3 scripts/query_db.py --bridge-matrix

# Browse or search cross-field bridges
python3 scripts/query_db.py --bridges --origin curated --limit 15
python3 scripts/query_db.py --bridges --search "mirror symmetry"

# Inspect an entry's relations & bridges
python3 scripts/query_db.py --neighbors an-connes-embedding-problem

# Shortest path between any two entries across the graph
python3 scripts/query_db.py --path lo-godel-second-incompleteness-theorem mp-quantum-geometric-langlands-conjecture

# Full-text search (SQLite FTS5)
python3 scripts/query_db.py --search "Birch Swinnerton-Dyer" --limit 5
python3 scripts/query_db.py --status open --era leading_open_question --limit 15

# Guided courses, worksheets (with solutions), and dynamic study paths
python3 scripts/query_db.py --courses --limit 10
python3 scripts/query_db.py --course crs-nt-euclid-primes-and-triples
python3 scripts/query_db.py --worksheet lsn-nt-unique-factorization-and-primes --with-answers
python3 scripts/query_db.py --study-path mp-quantum-geometric-langlands-conjecture --level undergraduate
```

## Sources & Attribution

Source papers were discovered and retrieved using:
- **OpenAlex** (https://help.openalex.org/)
- **arXiv API** (https://info.arxiv.org/help/api/index.html)

See [`exports/SUMMARY.md`](exports/SUMMARY.md) for the complete list of all 90 source papers, URLs, and entry counts, [`exports/BRIDGES.md`](exports/BRIDGES.md) for the visual cross-field bridge map, and [`exports/VERIFICATION_REPORT.md`](exports/VERIFICATION_REPORT.md) for deterministic provenance verification details.
