#!/usr/bin/env python3
"""Query & graph CLI for /home/peter/mathdb/mathdb.sqlite."""

from __future__ import annotations

import argparse
import collections
import json
import sqlite3

DB_PATH = "/home/peter/mathdb/mathdb.sqlite"

FIELD_CODE = {
    "Foundations, Mathematical Logic & Set Theory": "lo",
    "Number Theory & Arithmetic Geometry": "nt",
    "Algebra, Representation Theory & Category Theory": "al",
    "Algebraic & Complex Geometry": "ag",
    "Topology & Geometry": "tp",
    "Real, Complex, Harmonic & Functional Analysis": "an",
    "Differential Equations & Dynamical Systems": "de",
    "Combinatorics, Graph Theory & Discrete Mathematics": "co",
    "Probability, Stochastic Analysis & Statistics": "pr",
    "Theoretical Computer Science, Complexity & Information Theory": "cs",
    "Mathematical Physics & Quantum Mathematics": "mp",
    "Applied Mathematics, Optimization, Numerical Analysis & Game Theory": "ap",
}


def get_conn() -> sqlite3.Connection:
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def cmd_stats(conn: sqlite3.Connection) -> None:
    entries = conn.execute("SELECT COUNT(*) FROM entries").fetchone()[0]
    refs = conn.execute("SELECT COUNT(*) FROM primary_references").fetchone()[0]
    sources = conn.execute("SELECT COUNT(*) FROM source_papers").fetchone()[0]
    links = conn.execute("SELECT COUNT(*) FROM entry_sources").fetchone()[0]
    rel_tot = conn.execute("SELECT COUNT(*) FROM entry_relations").fetchone()[0]
    rel_res = conn.execute("SELECT COUNT(*) FROM entry_relations WHERE target_entry_id IS NOT NULL").fetchone()[0]
    br_tot = conn.execute("SELECT COUNT(*) FROM bridges").fetchone()[0]
    print(f"MathDB Stats: {entries} entries | {refs} primary references | {links} entry-source links | {sources} source papers")
    print(f"Graph Stats:  {rel_res}/{rel_tot} relations resolved ({rel_res/max(rel_tot,1)*100:.1f}%) | {br_tot} cross-field bridges")
    print("\nBy Primary Field:")
    for r in conn.execute("SELECT primary_field, COUNT(*) c FROM entries GROUP BY primary_field ORDER BY c DESC"):
        print(f"  {r['c']:4d}  {r['primary_field']}")
    print("\nBy Entry Type:")
    for r in conn.execute("SELECT entry_type, COUNT(*) c FROM entries GROUP BY entry_type ORDER BY c DESC"):
        print(f"  {r['c']:4d}  {r['entry_type']}")
    print("\nBy Status:")
    for r in conn.execute("SELECT status, COUNT(*) c FROM entries GROUP BY status ORDER BY c DESC"):
        print(f"  {r['c']:4d}  {r['status']}")
    print("\nBy Education Level:")
    for r in conn.execute("SELECT education_level, COUNT(*) c FROM entries GROUP BY education_level ORDER BY CASE education_level WHEN 'primary' THEN 1 WHEN 'secondary' THEN 2 WHEN 'undergraduate' THEN 3 WHEN 'graduate' THEN 4 ELSE 5 END"):
        print(f"  {r['c']:4d}  {r['education_level']}")
    print("\nBy Era Tier:")
    for r in conn.execute("SELECT era_tier, COUNT(*) c FROM entries GROUP BY era_tier ORDER BY c DESC"):
        print(f"  {r['c']:4d}  {r['era_tier']}")
    print("\nBridges by Origin:")
    for r in conn.execute("SELECT origin, COUNT(*) c FROM bridges GROUP BY origin ORDER BY c DESC"):
        print(f"  {r['c']:4d}  {r['origin']}")


def cmd_bridge_matrix(conn: sqlite3.Connection) -> None:
    codes = list(FIELD_CODE.values())
    mat: dict[tuple[str, str], int] = collections.defaultdict(int)
    adj: dict[str, set[str]] = collections.defaultdict(set)
    for r in conn.execute("SELECT field_a, field_b, total_bridges FROM domain_bridge_matrix"):
        ca, cb = FIELD_CODE.get(r["field_a"], "??"), FIELD_CODE.get(r["field_b"], "??")
        mat[(ca, cb)] = mat[(cb, ca)] = r["total_bridges"]
        adj[ca].add(cb)
        adj[cb].add(ca)

    # Connected components across 12 domains
    seen: set[str] = set()
    comps = 0
    for c in codes:
        if c not in seen:
            comps += 1
            q = collections.deque([c])
            seen.add(c)
            while q:
                u = q.popleft()
                for v in adj[u]:
                    if v not in seen:
                        seen.add(v)
                        q.append(v)

    total_pairs = sum(1 for i, a in enumerate(codes) for b in codes[i + 1:] if mat[(a, b)] > 0)
    print(f"12x12 Cross-Field Bridge Matrix ({total_pairs}/66 pairs connected | {comps} connected component(s))\n")
    print("     " + " ".join(f"{c:>4s}" for c in codes))
    for r in codes:
        vals = " ".join(f"{'·':>4s}" if r == c else f"{mat[(r, c)]:4d}" for c in codes)
        print(f"{r:>4s} {vals}")


def cmd_bridges(conn: sqlite3.Connection, args: argparse.Namespace) -> None:
    where = []
    params: list = []
    if args.search:
        sql = """
            SELECT b.*, es.name AS source_name, et.name AS target_name
            FROM bridges_fts f
            JOIN bridges b ON b.bridge_id = f.bridge_id
            JOIN entries es ON es.entry_id = b.source_entry_id
            JOIN entries et ON et.entry_id = b.target_entry_id
            WHERE bridges_fts MATCH ?
        """
        params.append(args.search)
        if args.field:
            sql += " AND (b.source_field LIKE ? OR b.target_field LIKE ?)"
            params += [f"%{args.field}%", f"%{args.field}%"]
        if args.field2:
            sql += " AND (b.source_field LIKE ? OR b.target_field LIKE ?)"
            params += [f"%{args.field2}%", f"%{args.field2}%"]
        if args.relation_type:
            sql += " AND b.relation_type = ?"
            params.append(args.relation_type)
        if args.origin:
            sql += " AND b.origin = ?"
            params.append(args.origin)
        sql += " ORDER BY bm25(bridges_fts) LIMIT ?"
        params.append(args.limit)
        rows = conn.execute(sql, params).fetchall()
    else:
        if args.field:
            where.append("(b.source_field LIKE ? OR b.target_field LIKE ?)")
            params += [f"%{args.field}%", f"%{args.field}%"]
        if args.field2:
            where.append("(b.source_field LIKE ? OR b.target_field LIKE ?)")
            params += [f"%{args.field2}%", f"%{args.field2}%"]
        if args.relation_type:
            where.append("b.relation_type = ?")
            params.append(args.relation_type)
        if args.origin:
            where.append("b.origin = ?")
            params.append(args.origin)
        clause = (" WHERE " + " AND ".join(where)) if where else ""
        params.append(args.limit)
        rows = conn.execute(f"""
            SELECT b.*, es.name AS source_name, et.name AS target_name
            FROM bridges b
            JOIN entries es ON es.entry_id = b.source_entry_id
            JOIN entries et ON et.entry_id = b.target_entry_id
            {clause}
            ORDER BY CASE b.origin WHEN 'curated' THEN 0 WHEN 'resolved_relation' THEN 1 ELSE 2 END, b.bridge_id
            LIMIT ?
        """, params).fetchall()

    items = [dict(r) for r in rows]
    if args.format == "json":
        print(json.dumps(items, indent=2, ensure_ascii=False))
        return
    if not items:
        print("No matching bridges.")
        return
    for b in items:
        ca, cb = FIELD_CODE.get(b["source_field"], "??"), FIELD_CODE.get(b["target_field"], "??")
        print(f"[{b['bridge_id']}] ({b['origin']} | {b['relation_type']}) {b['source_name']} [{ca}] <-> {b['target_name']} [{cb}]")
        print(f"  IDs: {b['source_entry_id']} -> {b['target_entry_id']}")
        print(f"  Mechanism: {b['mechanism']}")
        print(f"  Source: {b['source_paper_url']}")
        print()


def cmd_neighbors(conn: sqlite3.Connection, entry_id: str) -> None:
    ent = conn.execute("SELECT entry_id, name, primary_field, entry_type, status FROM entries WHERE entry_id = ?", (entry_id,)).fetchone()
    if not ent:
        print(f"Entry not found: {entry_id}")
        return
    print(f"[{ent['entry_id']}] {ent['name']} — {ent['primary_field']} ({ent['entry_type']} | {ent['status']})")

    bridges = conn.execute("""
        SELECT b.bridge_id, b.origin, b.relation_type, b.mechanism,
               b.source_entry_id, es.name AS sname, b.source_field,
               b.target_entry_id, et.name AS tname, b.target_field
        FROM bridges b
        JOIN entries es ON es.entry_id = b.source_entry_id
        JOIN entries et ON et.entry_id = b.target_entry_id
        WHERE b.source_entry_id = ? OR b.target_entry_id = ?
        ORDER BY CASE b.origin WHEN 'curated' THEN 0 WHEN 'resolved_relation' THEN 1 ELSE 2 END
    """, (entry_id, entry_id)).fetchall()
    print(f"\nCross-Field Bridges ({len(bridges)}):")
    for b in bridges:
        if b["source_entry_id"] == entry_id:
            print(f"  [{b['bridge_id']}|{b['origin']}|{b['relation_type']}] -> {b['target_entry_id']} ({b['tname']} | {FIELD_CODE.get(b['target_field'],'??')})")
        else:
            print(f"  [{b['bridge_id']}|{b['origin']}|{b['relation_type']}] <- {b['source_entry_id']} ({b['sname']} | {FIELD_CODE.get(b['source_field'],'??')})")
        print(f"      {b['mechanism']}")

    out_rel = conn.execute("""
        SELECT r.target_entry_id, e.name, e.primary_field, r.resolution_method
        FROM entry_relations r JOIN entries e ON e.entry_id = r.target_entry_id
        WHERE r.source_entry_id = ? AND r.target_entry_id IS NOT NULL
    """, (entry_id,)).fetchall()
    in_rel = conn.execute("""
        SELECT r.source_entry_id, e.name, e.primary_field, r.resolution_method
        FROM entry_relations r JOIN entries e ON e.entry_id = r.source_entry_id
        WHERE r.target_entry_id = ?
    """, (entry_id,)).fetchall()
    print(f"\nOutgoing Relations ({len(out_rel)}):")
    for r in out_rel:
        print(f"  -> {r['target_entry_id']} ({r['name']} | {FIELD_CODE.get(r['primary_field'],'??')}) [{r['resolution_method']}]")
    print(f"\nIncoming Relations ({len(in_rel)}):")
    for r in in_rel:
        print(f"  <- {r['source_entry_id']} ({r['name']} | {FIELD_CODE.get(r['primary_field'],'??')}) [{r['resolution_method']}]")


def cmd_path(conn: sqlite3.Connection, start_id: str, goal_id: str) -> None:
    ents = {r["entry_id"]: r for r in conn.execute("SELECT entry_id, name, primary_field FROM entries")}
    if start_id not in ents:
        print(f"Start entry not found: {start_id}")
        return
    if goal_id not in ents:
        print(f"Goal entry not found: {goal_id}")
        return

    adj: dict[str, list[tuple[str, str]]] = collections.defaultdict(list)
    for r in conn.execute("SELECT source_entry_id, target_entry_id, relation_type, origin FROM bridges"):
        lbl = f"bridge:{r['origin']}:{r['relation_type']}"
        adj[r["source_entry_id"]].append((r["target_entry_id"], lbl))
        adj[r["target_entry_id"]].append((r["source_entry_id"], lbl))
    for r in conn.execute("SELECT source_entry_id, target_entry_id, resolution_method FROM entry_relations WHERE target_entry_id IS NOT NULL"):
        lbl = f"relation:{r['resolution_method']}"
        adj[r["source_entry_id"]].append((r["target_entry_id"], lbl))
        adj[r["target_entry_id"]].append((r["source_entry_id"], lbl))

    q = collections.deque([start_id])
    parent: dict[str, tuple[str | None, str | None]] = {start_id: (None, None)}
    found = False
    while q:
        u = q.popleft()
        if u == goal_id:
            found = True
            break
        for v, lbl in adj[u]:
            if v not in parent:
                parent[v] = (u, lbl)
                q.append(v)

    if not found:
        print(f"No path found between {start_id} and {goal_id}.")
        return

    hops: list[tuple[str, str | None]] = []
    cur: str | None = goal_id
    while cur is not None:
        prev, lbl = parent[cur]
        hops.append((cur, lbl))
        cur = prev
    hops.reverse()
    print(f"Shortest path ({len(hops)-1} hops): {start_id} -> {goal_id}\n")
    for idx, (eid, lbl) in enumerate(hops):
        e = ents[eid]
        fc = FIELD_CODE.get(e["primary_field"], "??")
        if idx == 0:
            print(f"  [0] {eid} ({e['name']} | {fc})")
        else:
            print(f"      --({lbl})-->")
            print(f"  [{idx}] {eid} ({e['name']} | {fc})")


def hydrate(conn: sqlite3.Connection, row: sqlite3.Row, include_refs: bool = True) -> dict:
    d = {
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
        "aliases": json.loads(row["aliases_json"] or "[]"),
        "subfields": json.loads(row["subfields_json"] or "[]"),
        "msc2020_codes": json.loads(row["msc2020_codes_json"] or "[]"),
        "originators": json.loads(row["originators_json"] or "[]"),
        "related_entries": json.loads(row["related_entries_json"] or "[]"),
        "provenance": json.loads(row["provenance_json"] or "{}"),
    }
    if include_refs:
        refs = conn.execute(
            "SELECT citation_text, authors, year, title, doi_or_arxiv, role FROM primary_references WHERE entry_id = ?",
            (row["entry_id"],),
        ).fetchall()
        d["primary_references"] = [dict(r) for r in refs]
    return d


def render_table(items: list[dict]) -> None:
    if not items:
        print("No matching entries.")
        return
    for it in items:
        yr = f" ({it['year_formulated']})" if it.get("year_formulated") else ""
        print(f"[{it['entry_id']}] {it['name']}{yr} — {it['entry_type']} | {it['status']} | {it['education_level']}")
        print(f"  Field: {it['primary_field']} | Source: {it['source_paper_url']}")
        print(f"  Summary: {it['statement_summary']}")
        if it.get("originators"):
            print(f"  Originators: {', '.join(it['originators'])}")
        if it.get("primary_references"):
            print(f"  Refs ({len(it['primary_references'])}): {it['primary_references'][0]['citation_text'][:120]}")
        print()


def render_markdown(items: list[dict]) -> None:
    if not items:
        print("_No matching entries._")
        return
    for it in items:
        yr = f" ({it['year_formulated']})" if it.get("year_formulated") else ""
        print(f"### {it['name']}{yr} (`{it['entry_id']}`)")
        print(f"- **Type:** `{it['entry_type']}` | **Status:** `{it['status']}` | **Era:** `{it['era_tier']}`")
        print(f"- **Field:** {it['primary_field']}")
        print(f"- **Summary:** {it['statement_summary']}")
        if it.get("originators"):
            print(f"- **Originators:** {', '.join(it['originators'])}")
        if it.get("resolution_details"):
            print(f"- **Resolution / Progress:** {it['resolution_details']}")
        print(f"- **Source Paper:** [{it['source_paper_id']}]({it['source_paper_url']})")
        if it.get("primary_references"):
            print("- **References:**")
            for r in it["primary_references"][:5]:
                print(f"  - ({r['role']}) {r['citation_text']}")
        print()


def cmd_courses(conn: sqlite3.Connection, args: argparse.Namespace) -> None:
    where = []
    params: list = []
    if args.field:
        where.append("primary_field LIKE ?")
        params.append(f"%{args.field}%")
    if args.level:
        where.append("course_level = ?")
        params.append(args.level)
    clause = (" WHERE " + " AND ".join(where)) if where else ""
    params.append(args.limit)
    rows = conn.execute(
        f"""
        SELECT course_id, title, subtitle, primary_field, course_level, track,
               estimated_hours, lesson_count, problem_count, prerequisite_course_ids_json
        FROM courses
        {clause}
        ORDER BY CASE primary_field WHEN 'Cross-Field' THEN 0 ELSE 1 END,
                 primary_field,
                 CASE course_level
                   WHEN 'foundations' THEN 0
                   WHEN 'undergraduate' THEN 1
                   WHEN 'graduate' THEN 2
                   ELSE 3
                 END,
                 course_id
        LIMIT ?
        """,
        params,
    ).fetchall()
    items = [dict(r) for r in rows]
    if args.format == "json":
        print(json.dumps(items, indent=2, ensure_ascii=False))
        return
    if not items:
        print("No matching courses.")
        return
    for c in items:
        print(
            f"[{c['course_id']}] ({c['course_level']} | {c['estimated_hours']}h | "
            f"{c['lesson_count']} lessons, {c['problem_count']} problems) {c['title']}"
        )
        print(f"    {c['primary_field']}: {c['subtitle']}")


def cmd_course(conn: sqlite3.Connection, course_id: str, fmt: str) -> None:
    row = conn.execute("SELECT * FROM courses WHERE course_id = ?", (course_id,)).fetchone()
    if not row:
        print(f"Course not found: {course_id}")
        return
    lessons = conn.execute(
        "SELECT lesson_id, order_index, title, summary, estimated_minutes, worksheet_json, entry_ids_json "
        "FROM lessons WHERE course_id = ? ORDER BY order_index",
        (course_id,),
    ).fetchall()
    if fmt == "json":
        d = dict(row)
        d["prerequisite_course_ids"] = json.loads(d.pop("prerequisite_course_ids_json"))
        d["learning_outcomes"] = json.loads(d.pop("learning_outcomes_json"))
        d["lessons"] = [
            {
                "lesson_id": l["lesson_id"],
                "order_index": l["order_index"],
                "title": l["title"],
                "summary": l["summary"],
                "estimated_minutes": l["estimated_minutes"],
                "problem_count": len(json.loads(l["worksheet_json"]).get("problems") or []),
                "entry_ids": json.loads(l["entry_ids_json"]),
            }
            for l in lessons
        ]
        print(json.dumps(d, indent=2, ensure_ascii=False))
        return
    print(f"# {row['title']} (`{row['course_id']}`)")
    print(f"{row['subtitle']}\n")
    print(f"- **Field:** {row['primary_field']}  |  **Level:** `{row['course_level']}`  |  **Track:** {row['track']}")
    print(f"- **Estimated time:** {row['estimated_hours']} h  |  **Lessons:** {row['lesson_count']}  |  **Problems:** {row['problem_count']}")
    prereqs = json.loads(row["prerequisite_course_ids_json"])
    if prereqs:
        print(f"- **Prerequisite courses:** {', '.join(prereqs)}")
    print(f"- **Background:** {row['prerequisites_summary']}\n")
    print(row["description"] + "\n")
    print("## Learning Outcomes")
    for out in json.loads(row["learning_outcomes_json"]):
        print(f"- {out}")
    print("\n## Lessons")
    for l in lessons:
        pc = len(json.loads(l["worksheet_json"]).get("problems") or [])
        print(f"{l['order_index']}. **{l['title']}** (`{l['lesson_id']}`, {l['estimated_minutes']} min, {pc} worksheet problems)")
        print(f"   {l['summary']}")


def cmd_worksheet(conn: sqlite3.Connection, lesson_id: str, with_answers: bool, fmt: str) -> None:
    row = conn.execute(
        "SELECT l.lesson_id, l.title AS lesson_title, c.title AS course_title, l.worksheet_json "
        "FROM lessons l JOIN courses c ON c.course_id = l.course_id WHERE l.lesson_id = ?",
        (lesson_id,),
    ).fetchone()
    if not row:
        print(f"Lesson not found: {lesson_id}")
        return
    ws = json.loads(row["worksheet_json"])
    if fmt == "json":
        print(json.dumps(ws, indent=2, ensure_ascii=False))
        return
    print(f"# {ws['title']}")
    print(f"*{row['course_title']}: {row['lesson_title']} (`{lesson_id}`)*\n")
    print(f"{ws['instructions']}\n")
    for idx, p in enumerate(ws.get("problems") or [], start=1):
        print(f"## Problem {idx} [{p['difficulty']}] (`{p['problem_id']}`)")
        print(p["prompt"] + "\n")
        print(f"> **Hint:** {p['hint']}\n")
        if with_answers:
            print(f"**Answer:** {p['answer']}\n")
            print(f"**Worked Solution:**\n{p['worked_solution']}\n")


LEVEL_RANK = {
    "primary": 0,
    "secondary": 1,
    "undergraduate": 2,
    "graduate": 3,
    "research_frontier": 4,
}
ERA_RANK = {
    "foundations": 0,
    "classical": 1,
    "modern_framework": 2,
    "leading_open_question": 3,
}


def cmd_study_path(
    conn: sqlite3.Connection,
    target_query: str,
    starting_level: str,
    max_steps: int,
    fmt: str,
) -> None:
    target = conn.execute("SELECT * FROM entries WHERE entry_id = ?", (target_query,)).fetchone()
    if not target:
        safe_q = target_query.replace('"', ' ').strip()
        target = conn.execute(
            """
            SELECT e.* FROM entries_fts f
            JOIN entries e ON e.entry_id = f.entry_id
            WHERE entries_fts MATCH ?
            ORDER BY bm25(entries_fts)
            LIMIT 1
            """,
            (safe_q,),
        ).fetchone()
    if not target:
        like_q = f"%{target_query}%"
        target = conn.execute(
            "SELECT * FROM entries WHERE name LIKE ? OR subfields_json LIKE ? OR primary_field LIKE ? LIMIT 1",
            (like_q, like_q, like_q),
        ).fetchone()
    if not target:
        print(f"No entry or topic matched: {target_query}")
        return

    target_id = target["entry_id"]
    adj: dict[str, list[tuple[str, str, str | None]]] = collections.defaultdict(list)
    for r in conn.execute("SELECT source_entry_id, target_entry_id, resolution_method FROM entry_relations WHERE target_entry_id IS NOT NULL"):
        adj[r["source_entry_id"]].append((r["target_entry_id"], "relation", None))
        adj[r["target_entry_id"]].append((r["source_entry_id"], "relation", None))
    for b in conn.execute("SELECT source_entry_id, target_entry_id, origin, relation_type, mechanism FROM bridges"):
        lbl = f"bridge:{b['origin']}:{b['relation_type']}"
        adj[b["source_entry_id"]].append((b["target_entry_id"], lbl, b["mechanism"]))
        adj[b["target_entry_id"]].append((b["source_entry_id"], lbl, b["mechanism"]))

    entries_map = {
        r["entry_id"]: dict(r)
        for r in conn.execute(
            "SELECT entry_id, name, primary_field, education_level, era_tier, year_formulated, statement_summary, source_paper_id, source_paper_url FROM entries"
        )
    }

    # Expand up to depth 2 around target
    dist: dict[str, int] = {target_id: 0}
    frontier = collections.deque([target_id])
    via_edge: dict[str, tuple[str, str | None]] = {}
    while frontier:
        u = frontier.popleft()
        if dist[u] >= 2:
            continue
        for v, kind, mech in adj.get(u, []):
            if v not in entries_map or v in dist:
                continue
            dist[v] = dist[u] + 1
            via_edge[v] = (kind, mech)
            frontier.append(v)

    # Prefer curated bridges, lower level, earlier era
    start_rank = LEVEL_RANK.get(starting_level, 2)
    candidates = [eid for eid in dist if eid != target_id]
    def cand_score(eid: str) -> tuple:
        e = entries_map[eid]
        kind, _ = via_edge.get(eid, ("relation", None))
        curated_bonus = 0 if kind.startswith("bridge:curated") else (1 if kind.startswith("bridge:") else 2)
        lv_gap = abs(LEVEL_RANK.get(e["education_level"], 3) - min(start_rank, LEVEL_RANK.get(target["education_level"], 3)))
        return (curated_bonus, dist[eid], LEVEL_RANK.get(e["education_level"], 3), lv_gap, ERA_RANK.get(e["era_tier"], 2), e["year_formulated"] or 9999)

    chosen = [target_id] + sorted(candidates, key=cand_score)[: max(0, max_steps - 1)]

    # Sort from foundational -> target
    def order_key(eid: str) -> tuple:
        if eid == target_id:
            return (1, 99, 99, 9999, eid)
        e = entries_map[eid]
        return (0, LEVEL_RANK.get(e["education_level"], 3), ERA_RANK.get(e["era_tier"], 2), e["year_formulated"] or 9999, eid)

    ordered = sorted(chosen, key=order_key)
    steps = []
    for idx, eid in enumerate(ordered, start=1):
        e = entries_map[eid]
        kind, mech = via_edge.get(eid, ("target", None))
        steps.append({
            "step": idx,
            "entry_id": eid,
            "name": e["name"],
            "primary_field": e["primary_field"],
            "education_level": e["education_level"],
            "era_tier": e["era_tier"],
            "year_formulated": e["year_formulated"],
            "statement_summary": e["statement_summary"],
            "connection_kind": "target" if eid == target_id else kind,
            "mechanism": mech,
            "source_paper_id": e["source_paper_id"],
            "source_paper_url": e["source_paper_url"],
        })

    if fmt == "json":
        print(json.dumps({"target_entry_id": target_id, "starting_level": starting_level, "steps": steps}, indent=2, ensure_ascii=False))
        return

    print(f"# Study Path → {target['name']} (`{target_id}`)")
    print(f"*Starting level: `{starting_level}`  |  Steps: {len(steps)}*\n")
    for s in steps:
        yr = f", {s['year_formulated']}" if s["year_formulated"] else ""
        print(f"{s['step']}. **{s['name']}** (`{s['entry_id']}`) [{s['education_level']} · {s['era_tier']}{yr}]")
        print(f"   {s['statement_summary']}")
        if s["mechanism"]:
            print(f"   *Bridge:* {s['mechanism']}")
        print(f"   *Source:* [{s['source_paper_id']}]({s['source_paper_url']})\n")


def main() -> None:
    ap = argparse.ArgumentParser(description="Query & traverse MathDB SQLite database.")
    ap.add_argument("--stats", action="store_true", help="Show summary statistics.")
    ap.add_argument("--courses", action="store_true", help="List curated courses.")
    ap.add_argument("--course", type=str, metavar="COURSE_ID", help="Show course syllabus and lessons.")
    ap.add_argument("--worksheet", type=str, metavar="LESSON_ID", help="Print a lesson worksheet.")
    ap.add_argument("--with-answers", action="store_true", help="Include answers and full worked solutions with --worksheet.")
    ap.add_argument("--study-path", type=str, metavar="ENTRY_OR_QUERY", help="Generate a prerequisite-ordered study path to any entry or topic.")
    ap.add_argument("--steps", type=int, default=7, help="Max steps for --study-path (default: 7).")
    ap.add_argument("--bridge-matrix", action="store_true", help="Show 12x12 cross-domain bridge matrix.")
    ap.add_argument("--bridges", action="store_true", help="List/search cross-field bridges.")
    ap.add_argument("--neighbors", type=str, metavar="ENTRY_ID", help="Show relations and bridges for an entry.")
    ap.add_argument("--path", nargs=2, metavar=("FROM_ID", "TO_ID"), help="Shortest path across relations and bridges.")
    ap.add_argument("--search", type=str, help="Full-text search (FTS5).")
    ap.add_argument("--field", type=str, help="Substring match on primary_field.")
    ap.add_argument("--field2", type=str, help="Second field filter (for --bridges).")
    ap.add_argument("--relation-type", dest="relation_type", type=str, help="Bridge relation_type filter.")
    ap.add_argument("--origin", type=str, help="Bridge origin filter (curated|resolved_relation|shared_reference).")
    ap.add_argument("--type", dest="entry_type", type=str, help="Exact match on entry_type.")
    ap.add_argument("--status", type=str, help="Exact match on status.")
    ap.add_argument("--era", type=str, help="Exact match on era_tier.")
    ap.add_argument("--level", type=str, help="Exact match on education_level (primary|secondary|undergraduate|graduate|research_frontier).")
    ap.add_argument("--msc", type=str, help="Substring match on msc2020_codes.")
    ap.add_argument("--originator", type=str, help="Substring match on originators.")
    ap.add_argument("--entry", type=str, help="Fetch a single entry by exact entry_id.")
    ap.add_argument("--limit", type=int, default=20, help="Max results (default: 20).")
    ap.add_argument("--format", choices=["table", "json", "markdown"], default="table")
    args = ap.parse_args()

    conn = get_conn()
    if args.stats:
        cmd_stats(conn)
        return
    if args.courses:
        cmd_courses(conn, args)
        return
    if args.course:
        cmd_course(conn, args.course, args.format)
        return
    if args.worksheet:
        cmd_worksheet(conn, args.worksheet, args.with_answers, args.format)
        return
    if args.study_path:
        cmd_study_path(conn, args.study_path, args.level or "undergraduate", args.steps, args.format)
        return
    if args.bridge_matrix:
        cmd_bridge_matrix(conn)
        return
    if args.bridges:
        cmd_bridges(conn, args)
        return
    if args.neighbors:
        cmd_neighbors(conn, args.neighbors)
        return
    if args.path:
        cmd_path(conn, args.path[0], args.path[1])
        return

    if args.entry:
        row = conn.execute("SELECT * FROM entries WHERE entry_id = ?", (args.entry,)).fetchone()
        items = [hydrate(conn, row)] if row else []
    elif args.search:
        where = []
        params: list = [args.search]
        if args.field:
            where.append("e.primary_field LIKE ?")
            params.append(f"%{args.field}%")
        if args.entry_type:
            where.append("e.entry_type = ?")
            params.append(args.entry_type)
        if args.status:
            where.append("e.status = ?")
            params.append(args.status)
        if args.era:
            where.append("e.era_tier = ?")
            params.append(args.era)
        if args.level:
            where.append("e.education_level = ?")
            params.append(args.level)
        clause = (" AND " + " AND ".join(where)) if where else ""
        params.append(args.limit)
        sql = f"""
            SELECT e.* FROM entries_fts f
            JOIN entries e ON e.entry_id = f.entry_id
            WHERE entries_fts MATCH ?{clause}
            ORDER BY bm25(entries_fts)
            LIMIT ?
        """
        rows = conn.execute(sql, params).fetchall()
        items = [hydrate(conn, r) for r in rows]
    else:
        where = []
        params = []
        if args.field:
            where.append("primary_field LIKE ?")
            params.append(f"%{args.field}%")
        if args.entry_type:
            where.append("entry_type = ?")
            params.append(args.entry_type)
        if args.status:
            where.append("status = ?")
            params.append(args.status)
        if args.era:
            where.append("era_tier = ?")
            params.append(args.era)
        if args.level:
            where.append("education_level = ?")
            params.append(args.level)
        if args.msc:
            where.append("msc2020_codes_json LIKE ?")
            params.append(f"%{args.msc}%")
        if args.originator:
            where.append("originators_json LIKE ?")
            params.append(f"%{args.originator}%")
        clause = (" WHERE " + " AND ".join(where)) if where else ""
        params.append(args.limit)
        rows = conn.execute(f"SELECT * FROM entries{clause} ORDER BY primary_field, name LIMIT ?", params).fetchall()
        items = [hydrate(conn, r) for r in rows]

    if args.format == "json":
        print(json.dumps(items, indent=2, ensure_ascii=False))
    elif args.format == "markdown":
        render_markdown(items)
    else:
        render_table(items)


if __name__ == "__main__":
    main()
