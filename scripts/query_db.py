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


def main() -> None:
    ap = argparse.ArgumentParser(description="Query & traverse MathDB SQLite database.")
    ap.add_argument("--stats", action="store_true", help="Show summary statistics.")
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
