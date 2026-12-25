#!/usr/bin/env python3
"""Deterministically export mathdb.sqlite to a compact JSON bundle for the Flutter app."""

from __future__ import annotations

import json
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DB_PATH = ROOT / "mathdb.sqlite"
OUT_PATH = ROOT / "app" / "assets" / "data" / "mathdb_bundle.json"


def parse_json_list(raw: str | None) -> list[str]:
    if not raw:
        return []
    try:
        value = json.loads(raw)
        if isinstance(value, list):
            return [str(item) for item in value]
    except json.JSONDecodeError:
        pass
    return []


def main() -> None:
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row

    entries = []
    for row in conn.execute(
        """
        SELECT entry_id, name, entry_type, status, era_tier, education_level,
               primary_field, statement_summary, year_formulated, resolution_details,
               source_paper_id, source_paper_url, aliases_json, subfields_json,
               msc2020_codes_json, originators_json
        FROM entries
        ORDER BY entry_id
        """
    ):
        entries.append(
            {
                "entry_id": row["entry_id"],
                "name": row["name"],
                "entry_type": row["entry_type"],
                "status": row["status"],
                "era_tier": row["era_tier"],
                "education_level": row["education_level"],
                "primary_field": row["primary_field"],
                "statement_summary": row["statement_summary"],
                "year_formulated": row["year_formulated"],
                "resolution_details": row["resolution_details"],
                "source_paper_id": row["source_paper_id"],
                "source_paper_url": row["source_paper_url"],
                "aliases": parse_json_list(row["aliases_json"]),
                "subfields": parse_json_list(row["subfields_json"]),
                "msc2020_codes": parse_json_list(row["msc2020_codes_json"]),
                "originators": parse_json_list(row["originators_json"]),
            }
        )

    bridges = [
        dict(row)
        for row in conn.execute(
            """
            SELECT bridge_id, source_entry_id, target_entry_id,
                   source_field, target_field, relation_type,
                   mechanism, source_paper_id, source_paper_url, origin
            FROM bridges
            ORDER BY CASE origin WHEN 'curated' THEN 0 WHEN 'resolved_relation' THEN 1 ELSE 2 END, bridge_id
            """
        )
    ]

    relations = [
        dict(row)
        for row in conn.execute(
            """
            SELECT source_entry_id, target_entry_id, target_name, resolution_method
            FROM entry_relations
            WHERE target_entry_id IS NOT NULL
            ORDER BY source_entry_id, target_entry_id
            """
        )
    ]

    papers = []
    for row in conn.execute(
        """
        SELECT paper_id, title, authors_json, year, primary_field,
               arxiv_id, doi, openalex_id, url, license, entry_count
        FROM source_papers
        ORDER BY COALESCE(year, 0) DESC, paper_id
        """
    ):
        papers.append(
            {
                "paper_id": row["paper_id"],
                "title": row["title"],
                "authors": parse_json_list(row["authors_json"]),
                "year": row["year"],
                "primary_field": row["primary_field"],
                "arxiv_id": row["arxiv_id"],
                "doi": row["doi"],
                "openalex_id": row["openalex_id"],
                "url": row["url"],
                "license": row["license"],
                "entry_count": row["entry_count"],
            }
        )

    courses = []
    has_courses = conn.execute(
        "SELECT 1 FROM sqlite_master WHERE type='table' AND name='courses'"
    ).fetchone()
    lesson_count_total = 0
    problem_count_total = 0
    if has_courses:
        lessons_by_course: dict[str, list[dict]] = {}
        for lrow in conn.execute(
            """
            SELECT lesson_id, course_id, order_index, title, summary,
                   estimated_minutes, learning_objectives_json, motivation,
                   common_example_json, illustration_json, body_markdown,
                   worksheet_json, entry_ids_json, bridge_ids_json, paper_ids_json
            FROM lessons
            ORDER BY course_id, order_index
            """
        ):
            ws = json.loads(lrow["worksheet_json"])
            problem_count_total += len(ws.get("problems") or [])
            lesson_count_total += 1
            lessons_by_course.setdefault(lrow["course_id"], []).append(
                {
                    "lesson_id": lrow["lesson_id"],
                    "course_id": lrow["course_id"],
                    "order_index": lrow["order_index"],
                    "title": lrow["title"],
                    "summary": lrow["summary"],
                    "estimated_minutes": lrow["estimated_minutes"],
                    "learning_objectives": parse_json_list(lrow["learning_objectives_json"]),
                    "motivation": lrow["motivation"],
                    "common_example": json.loads(lrow["common_example_json"]),
                    "illustration": json.loads(lrow["illustration_json"]),
                    "body_markdown": lrow["body_markdown"],
                    "worksheet": ws,
                    "entry_ids": parse_json_list(lrow["entry_ids_json"]),
                    "bridge_ids": parse_json_list(lrow["bridge_ids_json"]),
                    "paper_ids": parse_json_list(lrow["paper_ids_json"]),
                }
            )
        for crow in conn.execute(
            """
            SELECT course_id, title, subtitle, description, primary_field,
                   course_level, track, estimated_hours, prerequisites_summary,
                   prerequisite_course_ids_json, learning_outcomes_json,
                   lesson_count, problem_count
            FROM courses
            ORDER BY CASE primary_field WHEN 'Cross-Field' THEN 0 ELSE 1 END,
                     primary_field,
                     CASE course_level
                       WHEN 'foundations' THEN 0
                       WHEN 'undergraduate' THEN 1
                       WHEN 'graduate' THEN 2
                       ELSE 3
                     END,
                     course_id
            """
        ):
            courses.append(
                {
                    "course_id": crow["course_id"],
                    "title": crow["title"],
                    "subtitle": crow["subtitle"],
                    "description": crow["description"],
                    "primary_field": crow["primary_field"],
                    "course_level": crow["course_level"],
                    "track": crow["track"],
                    "estimated_hours": crow["estimated_hours"],
                    "prerequisites_summary": crow["prerequisites_summary"],
                    "prerequisite_course_ids": parse_json_list(crow["prerequisite_course_ids_json"]),
                    "learning_outcomes": parse_json_list(crow["learning_outcomes_json"]),
                    "lesson_count": crow["lesson_count"],
                    "problem_count": crow["problem_count"],
                    "lessons": lessons_by_course.get(crow["course_id"], []),
                }
            )

    references = [
        dict(row)
        for row in conn.execute(
            """
            SELECT entry_id, citation_text, authors, year, title, doi_or_arxiv, role
            FROM primary_references
            ORDER BY entry_id, id
            """
        )
    ]

    sources = [
        dict(row)
        for row in conn.execute(
            """
            SELECT entry_id, paper_id, page_number, source_type, target_text
            FROM entry_sources
            ORDER BY entry_id, id
            """
        )
    ]

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    bundle = {
        "entries": entries,
        "bridges": bridges,
        "relations": relations,
        "papers": papers,
        "references": references,
        "sources": sources,
        "courses": courses,
    }
    OUT_PATH.write_text(
        json.dumps(bundle, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )

    size_mb = OUT_PATH.stat().st_size / (1024 * 1024)
    print(f"Exported {OUT_PATH} ({size_mb:.2f} MB)")
    print(
        f"  entries={len(entries)} bridges={len(bridges)} relations={len(relations)} "
        f"papers={len(papers)} references={len(references)} sources={len(sources)} "
        f"courses={len(courses)} lessons={lesson_count_total} problems={problem_count_total}"
    )


if __name__ == "__main__":
    main()
