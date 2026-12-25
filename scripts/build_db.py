#!/usr/bin/env python3
"""Deterministic merge, validation, deduplication, 4-stage relation resolver,
cross-field bridge materializer, SQLite builder, and exporter for MathDB."""

from __future__ import annotations

import csv
import glob
import json
import os
import pathlib
import re
import sqlite3
import tempfile
from collections import Counter, defaultdict

WORKSPACE = pathlib.Path("/home/peter/mathdb")
CURATION_DIR = WORKSPACE / "curation_outputs"
COURSES_DIR = WORKSPACE / "courses"
COURSES_OUT = WORKSPACE / "courses.json"
REGISTRY_PATH = WORKSPACE / "data" / "search" / "paper_registry.json"
CATALOG_TSV = WORKSPACE / "data" / "search" / "entries_catalog.tsv"
MERGED_OUT = WORKSPACE / "curation_outputs_merged.json"
DATASET_OUT = WORKSPACE / "curated_dataset.json"
BRIDGES_OUT = WORKSPACE / "bridges.json"
SQLITE_OUT = WORKSPACE / "mathdb.sqlite"
EXPORTS_DIR = WORKSPACE / "exports"

REQUIRED_KEYS = [
    "entry_id", "name", "aliases", "entry_type", "status", "era_tier",
    "primary_field", "subfields", "msc2020_codes", "statement_summary",
    "originators", "year_formulated", "resolution_details", "related_entries",
    "source_paper_id", "source_paper_url", "primary_references", "provenance",
]
REQUIRED_BRIDGE_KEYS = [
    "bridge_id", "source_entry_id", "source_name", "source_field",
    "target_entry_id", "target_name", "target_field",
    "relation_type", "mechanism", "source_paper_id", "source_paper_url", "provenance",
]

VALID_TYPES = {
    "theory", "theorem", "conjecture", "hypothesis",
    "open_problem", "program", "principle", "axiom_system",
}
VALID_STATUSES = {
    "open", "proved", "disproved", "independent",
    "partially_resolved", "foundational_framework", "conditional",
}
VALID_ERAS = {
    "foundations", "classical", "modern_framework", "leading_open_question",
}
VALID_LEVELS = {
    "primary", "secondary", "undergraduate", "graduate", "research_frontier",
}
VALID_COURSE_LEVELS = {
    "foundations", "undergraduate", "graduate", "research_frontier",
}
VALID_DIAGRAM_TYPES = {
    "concept_graph", "number_line", "function_plot",
    "commutative_flow", "step_ladder", "geometric_sketch",
}
VALID_DIFFICULTIES = {"warm_up", "core", "stretch"}


def infer_education_level(rec: dict) -> str:
    lv = rec.get("education_level")
    if isinstance(lv, str) and lv in VALID_LEVELS:
        return lv
    era = rec.get("era_tier", "")
    status = rec.get("status", "")
    if era == "leading_open_question":
        return "research_frontier"
    if era == "modern_framework" and status in {"open", "partially_resolved", "conditional"}:
        return "research_frontier"
    return "graduate"
VALID_FIELDS = {
    "Foundations, Mathematical Logic & Set Theory",
    "Number Theory & Arithmetic Geometry",
    "Algebra, Representation Theory & Category Theory",
    "Algebraic & Complex Geometry",
    "Topology & Geometry",
    "Real, Complex, Harmonic & Functional Analysis",
    "Differential Equations & Dynamical Systems",
    "Combinatorics, Graph Theory & Discrete Mathematics",
    "Probability, Stochastic Analysis & Statistics",
    "Theoretical Computer Science, Complexity & Information Theory",
    "Mathematical Physics & Quantum Mathematics",
    "Applied Mathematics, Optimization, Numerical Analysis & Game Theory",
}
FIELD_SHORT = {
    "Foundations, Mathematical Logic & Set Theory": "LO (Logic)",
    "Number Theory & Arithmetic Geometry": "NT (Number Theory)",
    "Algebra, Representation Theory & Category Theory": "AL (Algebra)",
    "Algebraic & Complex Geometry": "AG (Alg. Geometry)",
    "Topology & Geometry": "TP (Topology)",
    "Real, Complex, Harmonic & Functional Analysis": "AN (Analysis)",
    "Differential Equations & Dynamical Systems": "DE (Diff. Eq.)",
    "Combinatorics, Graph Theory & Discrete Mathematics": "CO (Combinatorics)",
    "Probability, Stochastic Analysis & Statistics": "PR (Probability)",
    "Theoretical Computer Science, Complexity & Information Theory": "CS (Complexity)",
    "Mathematical Physics & Quantum Mathematics": "MP (Math. Physics)",
    "Applied Mathematics, Optimization, Numerical Analysis & Game Theory": "AP (Applied Math)",
}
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
VALID_REF_ROLES = {"origin", "proof", "disproof", "major_progress", "survey", "related"}
VALID_SRC_TYPES = {"pdf_text", "pdf_table", "pdf_figure", "supplement_table", "supplement_text", "xml_text"}
VALID_BRIDGE_RELS = {
    "proves", "disproves", "implies", "equivalent_to", "generalizes",
    "dual_to", "uses_machinery_from", "structural_analogy", "shared_foundation",
    "explicit_relation", "shared_primary_reference",
}
STOPWORDS = {
    "the", "and", "for", "with", "over", "from", "into", "under", "that", "this",
    "via", "its", "their", "upon", "about", "type", "case", "form", "non",
}


def norm_key(s: str) -> str:
    s = s.lower().strip()
    s = re.sub(r"['’`]", "", s)
    s = re.sub(r"[^a-z0-9]+", " ", s)
    s = re.sub(r"\s+", " ", s).strip()
    s = re.sub(r"^the ", "", s)
    return s


def strip_parens(s: str) -> str:
    s2 = re.sub(r"\s*\([^)]*\)\s*", " ", s)
    return norm_key(s2)


def extract_acronyms(s: str) -> set[str]:
    acrs: set[str] = set()
    for m in re.findall(r"\(([A-Z][A-Za-z0-9]{1,7})\)", s):
        if sum(1 for c in m if c.isupper()) >= 2:
            acrs.add(m.upper())
    st = s.strip()
    if re.fullmatch(r"[A-Z][A-Z0-9]{1,7}", st):
        acrs.add(st)
    return acrs


def tokenize(s: str) -> set[str]:
    return {t for t in norm_key(s).split() if len(t) >= 3 and t not in STOPWORDS}


def type_family(entry_type: str) -> str:
    if entry_type in {"conjecture", "hypothesis", "open_problem"}:
        return "open_family"
    if entry_type in {"theory", "program", "axiom_system"}:
        return "framework_family"
    return entry_type


def normalize_file_path(fp: str) -> str:
    fp = fp.strip().replace("\\", "/")
    prefix = str(WORKSPACE).replace("\\", "/").rstrip("/") + "/"
    if fp.startswith(prefix):
        fp = fp[len(prefix):]
    if fp.startswith("./"):
        fp = fp[2:]
    return fp


def validate_record(rec: dict, source_file: str) -> tuple[bool, str | None, dict]:
    if not isinstance(rec, dict):
        return False, "record is not an object", rec
    missing = [k for k in REQUIRED_KEYS if k not in rec]
    if missing:
        return False, f"missing keys: {missing}", rec
    if rec["entry_type"] not in VALID_TYPES:
        return False, f"invalid entry_type: {rec['entry_type']}", rec
    if rec["status"] not in VALID_STATUSES:
        return False, f"invalid status: {rec['status']}", rec
    if rec["era_tier"] not in VALID_ERAS:
        return False, f"invalid era_tier: {rec['era_tier']}", rec
    if rec["primary_field"] not in VALID_FIELDS:
        return False, f"invalid primary_field: {rec['primary_field']}", rec
    if not isinstance(rec["name"], str) or len(rec["name"].strip()) < 2:
        return False, "invalid name", rec
    if not isinstance(rec["statement_summary"], str) or len(rec["statement_summary"].strip()) < 10:
        return False, "statement_summary too short", rec

    provs = rec["provenance"]
    if isinstance(provs, dict):
        prov_list = [provs]
    elif isinstance(provs, list) and provs:
        prov_list = provs
    else:
        return False, "invalid provenance container", rec

    cleaned_provs = []
    for pv in prov_list:
        if not isinstance(pv, dict):
            return False, "provenance item is not an object", rec
        fp = pv.get("file_path")
        if not isinstance(fp, str) or not fp.strip():
            return False, "provenance.file_path missing", rec
        fp = normalize_file_path(fp)
        if not fp.startswith("data/downloads/") or ".." in fp.split("/"):
            return False, f"provenance.file_path not under data/downloads/: {fp}", rec
        if not (WORKSPACE / fp).is_file():
            return False, f"provenance.file_path does not exist on disk: {fp}", rec
        pg = pv.get("page_number")
        if not isinstance(pg, int) or isinstance(pg, bool) or pg < 1:
            return False, f"invalid provenance.page_number: {pg}", rec
        tt = pv.get("target_text")
        if not isinstance(tt, str) or len(tt.strip()) < 5:
            return False, "provenance.target_text missing/too short", rec
        st = pv.get("source_type", "pdf_text")
        if st not in VALID_SRC_TYPES:
            st = "pdf_text"
        tp = pv.get("type", "text")
        if tp not in {"text", "image"}:
            tp = "text"
        cpv = dict(pv)
        cpv["file_path"] = fp
        cpv["source_type"] = st
        cpv["type"] = tp
        if isinstance(cpv.get("fields"), dict):
            new_fields = {}
            for fk, fv in cpv["fields"].items():
                if isinstance(fv, dict):
                    nfv = dict(fv)
                    if isinstance(nfv.get("file_path"), str) and nfv["file_path"].strip():
                        nfv["file_path"] = normalize_file_path(nfv["file_path"])
                    new_fields[fk] = nfv
                else:
                    new_fields[fk] = fv
            cpv["fields"] = new_fields
        cleaned_provs.append(cpv)

    out = dict(rec)
    out["education_level"] = infer_education_level(out)
    out["provenance"] = cleaned_provs[0] if len(cleaned_provs) == 1 else cleaned_provs

    for lk in ("aliases", "subfields", "msc2020_codes", "originators", "related_entries"):
        if not isinstance(out.get(lk), list):
            out[lk] = []
        else:
            out[lk] = [str(x).strip() for x in out[lk] if x is not None and str(x).strip()]

    refs = out.get("primary_references")
    if not isinstance(refs, list):
        refs = []
    clean_refs = []
    for rf in refs:
        if not isinstance(rf, dict):
            continue
        ct = str(rf.get("citation_text") or "").strip()
        if not ct:
            continue
        role = rf.get("role", "related")
        if role not in VALID_REF_ROLES:
            role = "related"
        yr = rf.get("year")
        if not isinstance(yr, int) or isinstance(yr, bool):
            yr = None
        clean_refs.append({
            "citation_text": ct,
            "authors": rf.get("authors") if isinstance(rf.get("authors"), str) else None,
            "year": yr,
            "title": rf.get("title") if isinstance(rf.get("title"), str) else None,
            "doi_or_arxiv": rf.get("doi_or_arxiv") if isinstance(rf.get("doi_or_arxiv"), str) else None,
            "role": role,
        })
    out["primary_references"] = clean_refs

    yf = out.get("year_formulated")
    if not isinstance(yf, int) or isinstance(yf, bool):
        out["year_formulated"] = None

    return True, None, out


def union_strs(a: list[str], b: list[str]) -> list[str]:
    seen = {norm_key(x) for x in a if norm_key(x)}
    res = list(a)
    for x in b:
        nk = norm_key(x)
        if nk and nk not in seen:
            seen.add(nk)
            res.append(x)
    return res


def union_refs(a: list[dict], b: list[dict]) -> list[dict]:
    seen = {norm_key(r["citation_text"])[:100] for r in a}
    res = list(a)
    for r in b:
        k = norm_key(r["citation_text"])[:100]
        if k and k not in seen:
            seen.add(k)
            res.append(r)
    return res


def prov_as_list(p) -> list[dict]:
    return p if isinstance(p, list) else [p]


def merge_pair(base: dict, inc: dict) -> dict:
    """Merge `inc` into `base`, keeping `base` (newer paper) status, era_tier, and resolution_details."""
    m = dict(base)
    if len(inc["statement_summary"]) > len(base["statement_summary"]):
        m["statement_summary"] = inc["statement_summary"]
    b_res = (base.get("resolution_details") or "").strip()
    i_res = (inc.get("resolution_details") or "").strip()
    if not b_res and i_res:
        m["resolution_details"] = inc["resolution_details"]
    if m.get("year_formulated") is None and inc.get("year_formulated") is not None:
        m["year_formulated"] = inc["year_formulated"]
    m["aliases"] = union_strs(base["aliases"], inc["aliases"])
    if norm_key(inc["name"]) != norm_key(base["name"]):
        m["aliases"] = union_strs(m["aliases"], [inc["name"]])
    m["subfields"] = union_strs(base["subfields"], inc["subfields"])
    m["msc2020_codes"] = union_strs(base["msc2020_codes"], inc["msc2020_codes"])
    m["originators"] = union_strs(base["originators"], inc["originators"])
    m["related_entries"] = union_strs(base["related_entries"], inc["related_entries"])
    m["primary_references"] = union_refs(base["primary_references"], inc["primary_references"])

    p_all = prov_as_list(base["provenance"])
    seen_p = {(p.get("paper_id"), p.get("page_number"), (p.get("target_text") or "")[:60]) for p in p_all}
    for p in prov_as_list(inc["provenance"]):
        key = (p.get("paper_id"), p.get("page_number"), (p.get("target_text") or "")[:60])
        if key not in seen_p:
            seen_p.add(key)
            p_all.append(p)
    m["provenance"] = p_all[0] if len(p_all) == 1 else p_all
    return m


class RelationResolver:
    """4-stage deterministic entity resolver: exact -> paren_stripped -> acronym -> token_match."""

    def __init__(self, entries: list[dict]) -> None:
        self.entries_by_id = {e["entry_id"]: e for e in entries}
        self.exact: dict[str, list[str]] = defaultdict(list)
        self.paren: dict[str, list[str]] = defaultdict(list)
        self.acronym: dict[str, list[str]] = defaultdict(list)
        self.token_inv: dict[str, list[str]] = defaultdict(list)
        self.tokens_of: dict[str, set[str]] = {}

        for e in entries:
            eid = e["entry_id"]
            names = [e["name"]] + list(e["aliases"])
            for nm in names:
                nk = norm_key(nm)
                if nk and eid not in self.exact[nk]:
                    self.exact[nk].append(eid)
                sp = strip_parens(nm)
                if sp and eid not in self.paren[sp]:
                    self.paren[sp].append(eid)
                for acr in extract_acronyms(nm):
                    if eid not in self.acronym[acr]:
                        self.acronym[acr].append(eid)
            toks = tokenize(e["name"])
            self.tokens_of[eid] = toks
            for t in toks:
                self.token_inv[t].append(eid)

    def _pick_unique(self, cands: list[str], source_id: str, source_field: str) -> str | None:
        cands = [c for c in cands if c != source_id]
        if not cands:
            return None
        if len(cands) == 1:
            return cands[0]
        same = [c for c in cands if self.entries_by_id[c]["primary_field"] == source_field]
        if len(same) == 1:
            return same[0]
        return None

    def resolve(self, target_name: str, source_id: str, source_field: str) -> tuple[str | None, str]:
        nk = norm_key(target_name)
        if not nk:
            return None, "unresolved"

        # 1. Exact match
        if nk in self.exact:
            picked = self._pick_unique(self.exact[nk], source_id, source_field)
            if picked:
                return picked, "exact"

        # 2. Parenthetical-stripped match
        sp = strip_parens(target_name)
        if sp and len(sp) >= 6 and sp in self.paren:
            picked = self._pick_unique(self.paren[sp], source_id, source_field)
            if picked:
                return picked, "paren_stripped"

        # 3. Acronym match (strictly unique globally or within domain)
        acrs = extract_acronyms(target_name)
        for acr in acrs:
            if acr in self.acronym:
                picked = self._pick_unique(self.acronym[acr], source_id, source_field)
                if picked:
                    return picked, "acronym"

        # 4. Token Jaccard match (>= 0.78, >= 3 shared tokens)
        qt = tokenize(target_name)
        if len(qt) >= 3:
            overlap: Counter[str] = Counter()
            for t in qt:
                for eid in self.token_inv.get(t, []):
                    if eid != source_id:
                        overlap[eid] += 1
            scored: list[tuple[float, int, str]] = []
            for eid, shared in overlap.items():
                if shared < 3:
                    continue
                et = self.tokens_of[eid]
                jacc = shared / len(qt | et)
                if jacc >= 0.78:
                    same_bonus = 1 if self.entries_by_id[eid]["primary_field"] == source_field else 0
                    scored.append((jacc, same_bonus, eid))
            if scored:
                scored.sort(key=lambda x: (x[0], x[1]), reverse=True)
                if len(scored) == 1 or scored[0][0] > scored[1][0] + 0.05 or (scored[0][1] == 1 and scored[1][1] == 0):
                    return scored[0][2], "token_match"

        return None, "unresolved"


def load_curated_bridges(entries_by_id: dict[str, dict]) -> tuple[list[dict], list[tuple[str, str]]]:
    bridges: list[dict] = []
    dropped: list[tuple[str, str]] = []
    seen_pairs: set[tuple[str, str]] = set()

    for path_str in sorted(glob.glob(str(CURATION_DIR / "bridges_*.json"))):
        bn = os.path.basename(path_str)
        if bn.endswith(".raw.json") or bn.endswith(".verification_report.json"):
            continue
        try:
            data = json.loads(pathlib.Path(path_str).read_text(encoding="utf-8"))
        except Exception as exc:
            dropped.append((bn, f"JSON parse error: {exc}"))
            continue
        if isinstance(data, dict) and isinstance(data.get("answer"), list):
            data = data["answer"]
        if not isinstance(data, list):
            dropped.append((bn, "bridges JSON is not a list"))
            continue
        for b in data:
            if not isinstance(b, dict):
                dropped.append((bn, "bridge record not an object"))
                continue
            missing = [k for k in REQUIRED_BRIDGE_KEYS if k not in b]
            if missing:
                dropped.append((f"{bn}:{b.get('bridge_id', '?')}", f"missing keys: {missing}"))
                continue
            sid, tid = b["source_entry_id"], b["target_entry_id"]
            if sid not in entries_by_id or tid not in entries_by_id:
                dropped.append((f"{bn}:{b['bridge_id']}", f"unknown entry_id: {sid} -> {tid}"))
                continue
            s_ent, t_ent = entries_by_id[sid], entries_by_id[tid]
            same_field = s_ent["primary_field"] == t_ent["primary_field"]
            same_level = s_ent.get("education_level") == t_ent.get("education_level")
            if same_field and same_level:
                dropped.append((f"{bn}:{b['bridge_id']}", "same primary_field and same education_level"))
                continue
            rel = b["relation_type"]
            if rel not in VALID_BRIDGE_RELS:
                dropped.append((f"{bn}:{b['bridge_id']}", f"invalid relation_type: {rel}"))
                continue
            pv = b.get("provenance")
            if not isinstance(pv, dict):
                dropped.append((f"{bn}:{b['bridge_id']}", "provenance must be an object"))
                continue
            fp = normalize_file_path(str(pv.get("file_path") or ""))
            if not fp.startswith("data/downloads/") or not (WORKSPACE / fp).is_file():
                dropped.append((f"{bn}:{b['bridge_id']}", f"missing provenance file: {fp}"))
                continue
            pair = (sid, tid)
            rev = (tid, sid)
            if pair in seen_pairs or rev in seen_pairs:
                continue
            seen_pairs.add(pair)
            pv_clean = dict(pv)
            pv_clean["file_path"] = fp
            if isinstance(pv_clean.get("fields"), dict):
                new_fields = {}
                for fk, fv in pv_clean["fields"].items():
                    if isinstance(fv, dict):
                        nfv = dict(fv)
                        if isinstance(nfv.get("file_path"), str) and nfv["file_path"].strip():
                            nfv["file_path"] = normalize_file_path(nfv["file_path"])
                        new_fields[fk] = nfv
                    else:
                        new_fields[fk] = fv
                pv_clean["fields"] = new_fields
            bridges.append({
                "bridge_id": b["bridge_id"],
                "source_entry_id": sid,
                "source_name": s_ent["name"],
                "source_field": s_ent["primary_field"],
                "target_entry_id": tid,
                "target_name": t_ent["name"],
                "target_field": t_ent["primary_field"],
                "relation_type": rel,
                "mechanism": str(b["mechanism"]).strip(),
                "source_paper_id": str(b["source_paper_id"]).strip(),
                "source_paper_url": str(b["source_paper_url"]).strip(),
                "provenance": pv_clean,
                "origin": "curated",
            })
    return bridges, dropped


def derive_auto_bridges(
    entries: list[dict],
    resolved_relations: list[tuple[str, str, str, str]],
    curated_bridges: list[dict],
) -> list[dict]:
    entries_by_id = {e["entry_id"]: e for e in entries}
    seen_pairs: set[tuple[str, str]] = set()
    for b in curated_bridges:
        a, c = b["source_entry_id"], b["target_entry_id"]
        seen_pairs.add((a, c))
        seen_pairs.add((c, a))

    auto: list[dict] = []
    # 1. Cross-field resolved entry_relations
    r_idx = 1
    for sid, tname, tid, method in resolved_relations:
        if not tid:
            continue
        s_ent, t_ent = entries_by_id[sid], entries_by_id[tid]
        if s_ent["primary_field"] == t_ent["primary_field"]:
            continue
        if (sid, tid) in seen_pairs or (tid, sid) in seen_pairs:
            continue
        seen_pairs.add((sid, tid))
        pv = prov_as_list(s_ent["provenance"])[0]
        auto.append({
            "bridge_id": f"br-rel-{r_idx:04d}",
            "source_entry_id": sid,
            "source_name": s_ent["name"],
            "source_field": s_ent["primary_field"],
            "target_entry_id": tid,
            "target_name": t_ent["name"],
            "target_field": t_ent["primary_field"],
            "relation_type": "explicit_relation",
            "mechanism": f"Source entry cites '{tname}' ({method} match to {t_ent['name']}) in {s_ent['source_paper_id']}.",
            "source_paper_id": s_ent["source_paper_id"],
            "source_paper_url": s_ent["source_paper_url"],
            "provenance": pv,
            "origin": "resolved_relation",
        })
        r_idx += 1

    # 2. Shared primary_references across distinct domains (capped at <= 12 entries per ref to avoid O(n^2) noise)
    ref_map: dict[str, list[tuple[str, str]]] = defaultdict(list)
    for e in entries:
        eid = e["entry_id"]
        for rf in e["primary_references"]:
            ref_key = None
            label = rf.get("title") or rf["citation_text"][:80]
            if rf.get("doi_or_arxiv") and len(rf["doi_or_arxiv"].strip()) >= 8:
                ref_key = "id:" + rf["doi_or_arxiv"].strip().lower()
            elif rf.get("title") and len(norm_key(rf["title"])) >= 18:
                ref_key = "title:" + norm_key(rf["title"])
            if ref_key:
                if all(x[0] != eid for x in ref_map[ref_key]):
                    ref_map[ref_key].append((eid, label))

    s_idx = 1
    for ref_key, items in ref_map.items():
        if len(items) < 2 or len(items) > 12:
            continue
        fields = {entries_by_id[eid]["primary_field"] for eid, _ in items}
        if len(fields) < 2:
            continue
        for i in range(len(items)):
            for j in range(i + 1, len(items)):
                sid, label = items[i]
                tid, _ = items[j]
                s_ent, t_ent = entries_by_id[sid], entries_by_id[tid]
                if s_ent["primary_field"] == t_ent["primary_field"]:
                    continue
                if (sid, tid) in seen_pairs or (tid, sid) in seen_pairs:
                    continue
                seen_pairs.add((sid, tid))
                pv = prov_as_list(s_ent["provenance"])[0]
                auto.append({
                    "bridge_id": f"br-ref-{s_idx:04d}",
                    "source_entry_id": sid,
                    "source_name": s_ent["name"],
                    "source_field": s_ent["primary_field"],
                    "target_entry_id": tid,
                    "target_name": t_ent["name"],
                    "target_field": t_ent["primary_field"],
                    "relation_type": "shared_primary_reference",
                    "mechanism": f"Both entries cite shared foundational reference: '{label}'.",
                    "source_paper_id": s_ent["source_paper_id"],
                    "source_paper_url": s_ent["source_paper_url"],
                    "provenance": pv,
                    "origin": "shared_reference",
                })
                s_idx += 1

    return auto


def build_sqlite(
    entries: list[dict],
    resolved_relations: list[tuple[str, str, str | None, str]],
    bridges: list[dict],
    registry: list[dict],
    paper_entry_counts: dict[str, int],
    courses: list[dict],
) -> None:
    EXPORTS_DIR.mkdir(parents=True, exist_ok=True)
    fd, tmp_path = tempfile.mkstemp(prefix="mathdb_", suffix=".sqlite", dir=str(WORKSPACE))
    os.close(fd)
    try:
        conn = sqlite3.connect(tmp_path)
        conn.execute("PRAGMA foreign_keys = ON;")
        cur = conn.cursor()

        cur.executescript("""
        CREATE TABLE source_papers (
            paper_id TEXT PRIMARY KEY,
            dirname TEXT,
            title TEXT,
            authors_json TEXT,
            year INTEGER,
            primary_field TEXT,
            arxiv_id TEXT,
            doi TEXT,
            openalex_id TEXT,
            url TEXT,
            local_file_path TEXT,
            license TEXT,
            entry_count INTEGER DEFAULT 0
        );

        CREATE TABLE entries (
            entry_id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            entry_type TEXT NOT NULL,
            status TEXT NOT NULL,
            era_tier TEXT NOT NULL,
            education_level TEXT NOT NULL,
            primary_field TEXT NOT NULL,
            statement_summary TEXT NOT NULL,
            year_formulated INTEGER,
            resolution_details TEXT,
            source_paper_id TEXT,
            source_paper_url TEXT,
            aliases_json TEXT,
            subfields_json TEXT,
            msc2020_codes_json TEXT,
            originators_json TEXT,
            related_entries_json TEXT,
            provenance_json TEXT NOT NULL
        );

        CREATE TABLE entry_sources (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            entry_id TEXT NOT NULL REFERENCES entries(entry_id) ON DELETE CASCADE,
            paper_id TEXT,
            file_path TEXT NOT NULL,
            page_number INTEGER,
            source_type TEXT,
            target_text TEXT
        );

        CREATE TABLE primary_references (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            entry_id TEXT NOT NULL REFERENCES entries(entry_id) ON DELETE CASCADE,
            citation_text TEXT NOT NULL,
            authors TEXT,
            year INTEGER,
            title TEXT,
            doi_or_arxiv TEXT,
            role TEXT
        );

        CREATE TABLE entry_relations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            source_entry_id TEXT NOT NULL REFERENCES entries(entry_id) ON DELETE CASCADE,
            target_name TEXT NOT NULL,
            target_entry_id TEXT REFERENCES entries(entry_id) ON DELETE SET NULL,
            resolution_method TEXT NOT NULL DEFAULT 'unresolved'
        );

        CREATE TABLE bridges (
            bridge_id TEXT PRIMARY KEY,
            source_entry_id TEXT NOT NULL REFERENCES entries(entry_id) ON DELETE CASCADE,
            target_entry_id TEXT NOT NULL REFERENCES entries(entry_id) ON DELETE CASCADE,
            source_field TEXT NOT NULL,
            target_field TEXT NOT NULL,
            relation_type TEXT NOT NULL,
            mechanism TEXT NOT NULL,
            source_paper_id TEXT,
            source_paper_url TEXT,
            provenance_json TEXT NOT NULL,
            origin TEXT NOT NULL
        );

        CREATE VIRTUAL TABLE entries_fts USING fts5(
            entry_id UNINDEXED,
            name,
            aliases,
            primary_field,
            education_level,
            subfields,
            statement_summary,
            originators,
            resolution_details,
            primary_references
        );

        CREATE VIRTUAL TABLE bridges_fts USING fts5(
            bridge_id UNINDEXED,
            source_name,
            target_name,
            source_field,
            target_field,
            relation_type,
            mechanism
        );

        CREATE VIEW domain_bridge_matrix AS
        SELECT
            CASE WHEN source_field < target_field THEN source_field ELSE target_field END AS field_a,
            CASE WHEN source_field < target_field THEN target_field ELSE source_field END AS field_b,
            COUNT(*) AS total_bridges,
            SUM(CASE WHEN origin = 'curated' THEN 1 ELSE 0 END) AS curated_bridges,
            SUM(CASE WHEN origin = 'resolved_relation' THEN 1 ELSE 0 END) AS relation_bridges,
            SUM(CASE WHEN origin = 'shared_reference' THEN 1 ELSE 0 END) AS shared_ref_bridges
        FROM bridges
        GROUP BY field_a, field_b
        ORDER BY total_bridges DESC;

        CREATE INDEX idx_entries_field ON entries(primary_field);
        CREATE INDEX idx_entries_type ON entries(entry_type);
        CREATE INDEX idx_entries_status ON entries(status);
        CREATE INDEX idx_entries_era ON entries(era_tier);
        CREATE INDEX idx_entries_level ON entries(education_level);
        CREATE INDEX idx_entry_sources_entry ON entry_sources(entry_id);
        CREATE INDEX idx_entry_sources_paper ON entry_sources(paper_id);
        CREATE INDEX idx_primary_refs_entry ON primary_references(entry_id);
        CREATE INDEX idx_entry_rel_src ON entry_relations(source_entry_id);
        CREATE INDEX idx_entry_rel_tgt ON entry_relations(target_entry_id);
        CREATE INDEX idx_bridges_src ON bridges(source_entry_id);
        CREATE INDEX idx_bridges_tgt ON bridges(target_entry_id);
        CREATE INDEX idx_bridges_fields ON bridges(source_field, target_field);
        CREATE INDEX idx_bridges_rel ON bridges(relation_type);

        CREATE TABLE courses (
            course_id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            subtitle TEXT NOT NULL,
            description TEXT NOT NULL,
            primary_field TEXT NOT NULL,
            course_level TEXT NOT NULL,
            track TEXT NOT NULL,
            estimated_hours REAL NOT NULL,
            prerequisites_summary TEXT NOT NULL,
            prerequisite_course_ids_json TEXT NOT NULL,
            learning_outcomes_json TEXT NOT NULL,
            lesson_count INTEGER NOT NULL DEFAULT 0,
            problem_count INTEGER NOT NULL DEFAULT 0
        );

        CREATE TABLE lessons (
            lesson_id TEXT PRIMARY KEY,
            course_id TEXT NOT NULL REFERENCES courses(course_id) ON DELETE CASCADE,
            order_index INTEGER NOT NULL,
            title TEXT NOT NULL,
            summary TEXT NOT NULL,
            estimated_minutes INTEGER NOT NULL,
            learning_objectives_json TEXT NOT NULL,
            motivation TEXT NOT NULL,
            common_example_json TEXT NOT NULL,
            illustration_json TEXT NOT NULL,
            body_markdown TEXT NOT NULL,
            worksheet_json TEXT NOT NULL,
            entry_ids_json TEXT NOT NULL,
            bridge_ids_json TEXT NOT NULL,
            paper_ids_json TEXT NOT NULL
        );

        CREATE TABLE lesson_entries (
            lesson_id TEXT NOT NULL REFERENCES lessons(lesson_id) ON DELETE CASCADE,
            entry_id TEXT NOT NULL REFERENCES entries(entry_id) ON DELETE CASCADE,
            PRIMARY KEY (lesson_id, entry_id)
        );

        CREATE TABLE lesson_bridges (
            lesson_id TEXT NOT NULL REFERENCES lessons(lesson_id) ON DELETE CASCADE,
            bridge_id TEXT NOT NULL REFERENCES bridges(bridge_id) ON DELETE CASCADE,
            PRIMARY KEY (lesson_id, bridge_id)
        );

        CREATE VIRTUAL TABLE courses_fts USING fts5(
            course_id UNINDEXED,
            lesson_id UNINDEXED,
            title,
            primary_field,
            course_level,
            track,
            summary,
            motivation
        );

        CREATE INDEX idx_courses_field ON courses(primary_field);
        CREATE INDEX idx_courses_level ON courses(course_level);
        CREATE INDEX idx_lessons_course ON lessons(course_id, order_index);
        CREATE INDEX idx_lesson_entries_entry ON lesson_entries(entry_id);
        CREATE INDEX idx_lesson_bridges_bridge ON lesson_bridges(bridge_id);
        """)

        for r in registry:
            pid = r["paper_id"]
            dn = r["dirname"]
            pdf_name = r.get("pdf_filename") or "main.pdf"
            local_fp = f"data/downloads/{dn}/{pdf_name}" if (WORKSPACE / "data" / "downloads" / dn / pdf_name).is_file() else None
            lic = None
            lp = WORKSPACE / "data" / "downloads" / dn / "logs.json"
            if lp.is_file():
                try:
                    lg = json.loads(lp.read_text(encoding="utf-8"))
                    for v in (lg.get("found") or {}).values():
                        if isinstance(v, dict) and v.get("license") and v["license"] != "unknown":
                            lic = v["license"]
                            break
                except Exception:
                    pass
            cur.execute("""
                INSERT OR REPLACE INTO source_papers
                (paper_id, dirname, title, authors_json, year, primary_field, arxiv_id, doi, openalex_id, url, local_file_path, license, entry_count)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                pid, dn, r.get("title"), json.dumps(r.get("authors") or []), r.get("year"),
                r.get("primary_field"), r.get("arxiv"), r.get("doi"), r.get("openalex"),
                r.get("url"), local_fp, lic, paper_entry_counts.get(pid, 0),
            ))

        for e in entries:
            cur.execute("""
                INSERT INTO entries
                (entry_id, name, entry_type, status, era_tier, education_level, primary_field, statement_summary,
                 year_formulated, resolution_details, source_paper_id, source_paper_url,
                 aliases_json, subfields_json, msc2020_codes_json, originators_json,
                 related_entries_json, provenance_json)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                e["entry_id"], e["name"], e["entry_type"], e["status"], e["era_tier"],
                e["education_level"], e["primary_field"], e["statement_summary"], e.get("year_formulated"),
                e.get("resolution_details"), e.get("source_paper_id"), e.get("source_paper_url"),
                json.dumps(e["aliases"]), json.dumps(e["subfields"]), json.dumps(e["msc2020_codes"]),
                json.dumps(e["originators"]), json.dumps(e["related_entries"]),
                json.dumps(e["provenance"]),
            ))
            for pv in prov_as_list(e["provenance"]):
                cur.execute("""
                    INSERT INTO entry_sources (entry_id, paper_id, file_path, page_number, source_type, target_text)
                    VALUES (?, ?, ?, ?, ?, ?)
                """, (
                    e["entry_id"], pv.get("paper_id"), pv["file_path"],
                    pv.get("page_number"), pv.get("source_type"), pv.get("target_text"),
                ))
            ref_texts = []
            for rf in e["primary_references"]:
                ref_texts.append(rf["citation_text"])
                cur.execute("""
                    INSERT INTO primary_references (entry_id, citation_text, authors, year, title, doi_or_arxiv, role)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                """, (
                    e["entry_id"], rf["citation_text"], rf.get("authors"),
                    rf.get("year"), rf.get("title"), rf.get("doi_or_arxiv"), rf.get("role"),
                ))
            cur.execute("""
                INSERT INTO entries_fts
                (entry_id, name, aliases, primary_field, education_level, subfields, statement_summary, originators, resolution_details, primary_references)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                e["entry_id"], e["name"], " ; ".join(e["aliases"]), e["primary_field"],
                e["education_level"], " ; ".join(e["subfields"]), e["statement_summary"],
                " ; ".join(e["originators"]), e.get("resolution_details") or "", " ; ".join(ref_texts),
            ))

        for sid, tname, tid, method in resolved_relations:
            cur.execute("""
                INSERT INTO entry_relations (source_entry_id, target_name, target_entry_id, resolution_method)
                VALUES (?, ?, ?, ?)
            """, (sid, tname, tid, method))

        for b in bridges:
            cur.execute("""
                INSERT INTO bridges
                (bridge_id, source_entry_id, target_entry_id, source_field, target_field,
                 relation_type, mechanism, source_paper_id, source_paper_url, provenance_json, origin)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                b["bridge_id"], b["source_entry_id"], b["target_entry_id"],
                b["source_field"], b["target_field"], b["relation_type"], b["mechanism"],
                b["source_paper_id"], b["source_paper_url"], json.dumps(b["provenance"]), b["origin"],
            ))
            cur.execute("""
                INSERT INTO bridges_fts
                (bridge_id, source_name, target_name, source_field, target_field, relation_type, mechanism)
                VALUES (?, ?, ?, ?, ?, ?, ?)
            """, (
                b["bridge_id"], b["source_name"], b["target_name"],
                b["source_field"], b["target_field"], b["relation_type"], b["mechanism"],
            ))

        for c in courses:
            lessons = c["lessons"]
            prob_count = sum(len(lsn["worksheet"]["problems"]) for lsn in lessons)
            cur.execute("""
                INSERT INTO courses
                (course_id, title, subtitle, description, primary_field, course_level, track,
                 estimated_hours, prerequisites_summary, prerequisite_course_ids_json,
                 learning_outcomes_json, lesson_count, problem_count)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                c["course_id"], c["title"], c["subtitle"], c["description"],
                c["primary_field"], c["course_level"], c["track"],
                float(c["estimated_hours"]), c["prerequisites_summary"],
                json.dumps(c["prerequisite_course_ids"]), json.dumps(c["learning_outcomes"]),
                len(lessons), prob_count,
            ))
            cur.execute("""
                INSERT INTO courses_fts
                (course_id, lesson_id, title, primary_field, course_level, track, summary, motivation)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                c["course_id"], "", c["title"] + ": " + c["subtitle"],
                c["primary_field"], c["course_level"], c["track"],
                c["description"], c["prerequisites_summary"],
            ))
            for lsn in lessons:
                cur.execute("""
                    INSERT INTO lessons
                    (lesson_id, course_id, order_index, title, summary, estimated_minutes,
                     learning_objectives_json, motivation, common_example_json, illustration_json,
                     body_markdown, worksheet_json, entry_ids_json, bridge_ids_json, paper_ids_json)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, (
                    lsn["lesson_id"], c["course_id"], int(lsn["order_index"]),
                    lsn["title"], lsn["summary"], int(lsn["estimated_minutes"]),
                    json.dumps(lsn["learning_objectives"]), lsn["motivation"],
                    json.dumps(lsn["common_example"]), json.dumps(lsn["illustration"]),
                    lsn["body_markdown"], json.dumps(lsn["worksheet"]),
                    json.dumps(lsn["entry_ids"]), json.dumps(lsn["bridge_ids"]),
                    json.dumps(lsn["paper_ids"]),
                ))
                for eid in lsn["entry_ids"]:
                    cur.execute(
                        "INSERT OR IGNORE INTO lesson_entries (lesson_id, entry_id) VALUES (?, ?)",
                        (lsn["lesson_id"], eid),
                    )
                for bid in lsn["bridge_ids"]:
                    cur.execute(
                        "INSERT OR IGNORE INTO lesson_bridges (lesson_id, bridge_id) VALUES (?, ?)",
                        (lsn["lesson_id"], bid),
                    )
                cur.execute("""
                    INSERT INTO courses_fts
                    (course_id, lesson_id, title, primary_field, course_level, track, summary, motivation)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """, (
                    c["course_id"], lsn["lesson_id"], lsn["title"],
                    c["primary_field"], c["course_level"], c["track"],
                    lsn["summary"], lsn["motivation"],
                ))

        conn.commit()
        conn.close()
        os.replace(tmp_path, SQLITE_OUT)
    except Exception:
        if os.path.exists(tmp_path):
            os.unlink(tmp_path)
        raise


def write_exports(
    entries: list[dict],
    bridges: list[dict],
    registry: list[dict],
    paper_entry_counts: dict[str, int],
    dropped: list[tuple[str, str]],
    rel_methods: Counter,
) -> None:
    EXPORTS_DIR.mkdir(parents=True, exist_ok=True)

    # Catalog TSV for bridge curators
    with open(CATALOG_TSV, "w", encoding="utf-8") as f:
        f.write("entry_id\tprimary_field\teducation_level\tentry_type\tstatus\tname\tsource_paper_id\n")
        for e in sorted(entries, key=lambda x: (x["primary_field"], x["education_level"], x["entry_id"])):
            nm = e["name"].replace("\t", " ").replace("\n", " ")
            f.write(f"{e['entry_id']}\t{e['primary_field']}\t{e['education_level']}\t{e['entry_type']}\t{e['status']}\t{nm}\t{e['source_paper_id']}\n")

    # JSONL
    with open(EXPORTS_DIR / "mathdb.jsonl", "w", encoding="utf-8") as f:
        for e in entries:
            f.write(json.dumps(e, ensure_ascii=False) + "\n")

    # CSV
    csv_fields = [
        "entry_id", "name", "aliases", "entry_type", "status", "era_tier", "education_level",
        "primary_field", "subfields", "msc2020_codes", "statement_summary",
        "originators", "year_formulated", "resolution_details", "related_entries",
        "source_paper_id", "source_paper_url", "reference_count", "primary_references",
    ]
    with open(EXPORTS_DIR / "mathdb.csv", "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=csv_fields)
        w.writeheader()
        for e in entries:
            w.writerow({
                "entry_id": e["entry_id"],
                "name": e["name"],
                "aliases": " | ".join(e["aliases"]),
                "entry_type": e["entry_type"],
                "status": e["status"],
                "era_tier": e["era_tier"],
                "education_level": e["education_level"],
                "primary_field": e["primary_field"],
                "subfields": " | ".join(e["subfields"]),
                "msc2020_codes": " | ".join(e["msc2020_codes"]),
                "statement_summary": e["statement_summary"],
                "originators": " | ".join(e["originators"]),
                "year_formulated": e["year_formulated"] if e["year_formulated"] is not None else "",
                "resolution_details": e.get("resolution_details") or "",
                "related_entries": " | ".join(e["related_entries"]),
                "source_paper_id": e["source_paper_id"],
                "source_paper_url": e["source_paper_url"],
                "reference_count": len(e["primary_references"]),
                "primary_references": " || ".join(r["citation_text"] for r in e["primary_references"]),
            })

    # Bridges CSV
    b_fields = [
        "bridge_id", "origin", "relation_type", "source_entry_id", "source_name", "source_field",
        "target_entry_id", "target_name", "target_field", "mechanism", "source_paper_id", "source_paper_url",
    ]
    with open(EXPORTS_DIR / "bridges.csv", "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=b_fields)
        w.writeheader()
        for b in bridges:
            w.writerow({k: b[k] for k in b_fields})

    # BRIDGES.md
    by_origin = Counter(b["origin"] for b in bridges)
    pair_counts: Counter[tuple[str, str]] = Counter()
    for b in bridges:
        a, c = sorted([b["source_field"], b["target_field"]])
        pair_counts[(a, c)] += 1

    b_lines = [
        "# MathDB Cross-Field Bridge Map",
        "",
        f"- **Total Cross-Field Bridges:** {len(bridges)}",
        f"- **Curated (Literature-Grounded):** {by_origin.get('curated', 0)}",
        f"- **Resolved Cross-Field Relations:** {by_origin.get('resolved_relation', 0)}",
        f"- **Shared Primary Reference Links:** {by_origin.get('shared_reference', 0)}",
        f"- **Connected Domain Pairs:** {len(pair_counts)} / 66",
        "",
        "## Cross-Domain Graph (Mermaid)",
        "",
        "```mermaid",
        "graph LR",
    ]
    for fld, code in FIELD_CODE.items():
        b_lines.append(f'    {code}["{FIELD_SHORT[fld]}"]')
    for (fa, fb), cnt in pair_counts.most_common():
        if cnt >= 2:
            b_lines.append(f"    {FIELD_CODE[fa]} ---|{cnt}| {FIELD_CODE[fb]}")
    b_lines += [
        "```",
        "",
        "## Top Connected Domain Pairs",
        "| Field A | Field B | Bridges |",
        "|---|---|---:|",
    ]
    for (fa, fb), cnt in pair_counts.most_common(30):
        b_lines.append(f"| {FIELD_SHORT[fa]} | {FIELD_SHORT[fb]} | {cnt} |")

    curated_only = [b for b in bridges if b["origin"] == "curated"]
    if curated_only:
        b_lines += ["", "## Curated Cross-Field Bridges", "| ID | Source | Target | Relation | Mechanism | Paper |", "|---|---|---|---|---|---|"]
        for b in curated_only:
            mech = b["mechanism"].replace("|", "\\|").replace("\n", " ")
            b_lines.append(
                f"| `{b['bridge_id']}` | **{b['source_name']}** (`{FIELD_CODE[b['source_field']]}`) | "
                f"**{b['target_name']}** (`{FIELD_CODE[b['target_field']]}`) | `{b['relation_type']}` | "
                f"{mech} | [{b['source_paper_id']}]({b['source_paper_url']}) |"
            )
    (EXPORTS_DIR / "BRIDGES.md").write_text("\n".join(b_lines) + "\n", encoding="utf-8")

    # SUMMARY.md
    by_field = Counter(e["primary_field"] for e in entries)
    by_type = Counter(e["entry_type"] for e in entries)
    by_status = Counter(e["status"] for e in entries)
    by_era = Counter(e["era_tier"] for e in entries)
    total_refs = sum(len(e["primary_references"]) for e in entries)
    total_rel = sum(rel_methods.values())
    resolved_rel = total_rel - rel_methods.get("unresolved", 0)

    lines = [
        "# MathDB Summary",
        "",
        f"- **Deduplicated Entries:** {len(entries)}",
        f"- **Total Primary References:** {total_refs}",
        f"- **Entry Relations Resolved:** {resolved_rel} / {total_rel} ({resolved_rel/max(total_rel,1)*100:.1f}%)",
        f"- **Cross-Field Bridges:** {len(bridges)} (curated={by_origin.get('curated',0)}, relation={by_origin.get('resolved_relation',0)}, shared_ref={by_origin.get('shared_reference',0)})",
        f"- **Source Papers in Registry:** {len(registry)}",
        f"- **Papers with Extracted Entries:** {sum(1 for r in registry if paper_entry_counts.get(r['paper_id'], 0) > 0)}",
        f"- **Dropped / Ungrounded Records:** {len(dropped)}",
        "",
        "## By Primary Field",
        "| Field | Entries |",
        "|---|---:|",
    ]
    for k, v in by_field.most_common():
        lines.append(f"| {k} | {v} |")

    by_level = Counter(e["education_level"] for e in entries)
    lines += ["", "## By Education Level", "| Education Level | Entries |", "|---|---:|"]
    for lv in ("primary", "secondary", "undergraduate", "graduate", "research_frontier"):
        lines.append(f"| `{lv}` | {by_level.get(lv, 0)} |")

    lines += ["", "## By Entry Type", "| Type | Entries |", "|---|---:|"]
    for k, v in by_type.most_common():
        lines.append(f"| `{k}` | {v} |")

    lines += ["", "## By Status", "| Status | Entries |", "|---|---:|"]
    for k, v in by_status.most_common():
        lines.append(f"| `{k}` | {v} |")

    lines += ["", "## By Era Tier", "| Era Tier | Entries |", "|---|---:|"]
    for k, v in by_era.most_common():
        lines.append(f"| `{k}` | {v} |")

    lines += ["", "## Source Papers", "| Domain | Paper ID | Year | Title | URL | Entries |", "|---|---|---:|---|---|---:|"]
    for r in registry:
        pid = r["paper_id"]
        lines.append(f"| `{r['domain_code']}` | `{pid}` | {r.get('year') or ''} | {r['title']} | {r['url']} | {paper_entry_counts.get(pid, 0)} |")

    (EXPORTS_DIR / "SUMMARY.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def load_and_validate_courses(
    entries_by_id: dict[str, dict],
    bridges_by_id: dict[str, dict],
    paper_ids: set[str],
) -> list[dict]:
    if not COURSES_DIR.is_dir():
        return []
    course_files = sorted(COURSES_DIR.glob("*.json"))
    if not course_files:
        return []

    courses: list[dict] = []
    seen_course_ids: set[str] = set()
    seen_lesson_ids: set[str] = set()
    seen_problem_ids: set[str] = set()
    errors: list[str] = []
    valid_course_fields = VALID_FIELDS | {"Cross-Field"}

    for cf in course_files:
        try:
            data = json.loads(cf.read_text(encoding="utf-8"))
        except Exception as exc:
            errors.append(f"{cf.name}: JSON parse error: {exc}")
            continue
        if not isinstance(data, list):
            errors.append(f"{cf.name}: top-level JSON must be a list of courses")
            continue
        for c in data:
            if not isinstance(c, dict):
                errors.append(f"{cf.name}: course item must be an object")
                continue
            cid = c.get("course_id", "<missing>")
            if not isinstance(cid, str) or not re.fullmatch(r"crs-[a-z0-9-]+", cid):
                errors.append(f"{cf.name}: invalid course_id '{cid}'")
                continue
            if cid in seen_course_ids:
                errors.append(f"{cf.name}: duplicate course_id '{cid}'")
                continue
            seen_course_ids.add(cid)

            for req in (
                "title", "subtitle", "description", "primary_field", "course_level",
                "track", "estimated_hours", "prerequisites_summary",
                "prerequisite_course_ids", "learning_outcomes", "lessons",
            ):
                if req not in c:
                    errors.append(f"{cid}: missing required field '{req}'")

            if c.get("primary_field") not in valid_course_fields:
                errors.append(f"{cid}: invalid primary_field '{c.get('primary_field')}'")
            if c.get("course_level") not in VALID_COURSE_LEVELS:
                errors.append(f"{cid}: invalid course_level '{c.get('course_level')}'")
            if not isinstance(c.get("lessons"), list) or len(c["lessons"]) < 4:
                errors.append(f"{cid}: must contain at least 4 lessons")
                continue

            for lsn in c["lessons"]:
                lid = lsn.get("lesson_id", "<missing>")
                if not isinstance(lid, str) or not re.fullmatch(r"lsn-[a-z0-9-]+", lid):
                    errors.append(f"{cid}: invalid lesson_id '{lid}'")
                    continue
                if lid in seen_lesson_ids:
                    errors.append(f"{cid}: duplicate lesson_id '{lid}'")
                    continue
                seen_lesson_ids.add(lid)

                for req in (
                    "order_index", "title", "summary", "estimated_minutes",
                    "learning_objectives", "motivation", "common_example",
                    "illustration", "body_markdown", "entry_ids", "bridge_ids",
                    "paper_ids", "worksheet",
                ):
                    if req not in lsn:
                        errors.append(f"{lid}: missing required field '{req}'")

                if not isinstance(lsn.get("motivation"), str) or len(lsn["motivation"].strip()) < 60:
                    errors.append(f"{lid}: motivation must be at least 60 characters")
                if not isinstance(lsn.get("body_markdown"), str) or len(lsn["body_markdown"].strip()) < 150:
                    errors.append(f"{lid}: body_markdown must be at least 150 characters")

                ex = lsn.get("common_example") or {}
                if not (isinstance(ex, dict) and ex.get("title") and ex.get("setup") and isinstance(ex.get("steps"), list) and len(ex["steps"]) >= 2 and ex.get("takeaway")):
                    errors.append(f"{lid}: common_example incomplete")

                ill = lsn.get("illustration") or {}
                if not (isinstance(ill, dict) and ill.get("title") and ill.get("caption") and ill.get("diagram_type") in VALID_DIAGRAM_TYPES):
                    errors.append(f"{lid}: illustration invalid or missing required keys")

                eids = lsn.get("entry_ids") or []
                if not eids:
                    errors.append(f"{lid}: must anchor at least 1 entry_id")
                for eid in eids:
                    if eid not in entries_by_id:
                        errors.append(f"{lid}: unknown entry_id '{eid}'")
                for bid in (lsn.get("bridge_ids") or []):
                    if bid not in bridges_by_id:
                        errors.append(f"{lid}: unknown bridge_id '{bid}'")
                pids = lsn.get("paper_ids") or []
                if not pids:
                    errors.append(f"{lid}: must anchor at least 1 paper_id")
                for pid in pids:
                    if pid not in paper_ids:
                        errors.append(f"{lid}: unknown paper_id '{pid}'")

                ws = lsn.get("worksheet") or {}
                probs = ws.get("problems") if isinstance(ws, dict) else None
                if not isinstance(probs, list) or len(probs) < 3:
                    errors.append(f"{lid}: worksheet must contain at least 3 problems")
                else:
                    diffs = set()
                    for p in probs:
                        pid_str = p.get("problem_id", "<missing>")
                        if not isinstance(pid_str, str) or not re.fullmatch(r"prb-[a-z0-9-]+", pid_str):
                            errors.append(f"{lid}: invalid problem_id '{pid_str}'")
                            continue
                        if pid_str in seen_problem_ids:
                            errors.append(f"{lid}: duplicate problem_id '{pid_str}'")
                            continue
                        seen_problem_ids.add(pid_str)
                        diff = p.get("difficulty")
                        if diff not in VALID_DIFFICULTIES:
                            errors.append(f"{pid_str}: invalid difficulty '{diff}'")
                        else:
                            diffs.add(diff)
                        for preq in ("prompt", "hint", "answer", "worked_solution"):
                            if not isinstance(p.get(preq), str) or not p[preq].strip():
                                errors.append(f"{pid_str}: missing '{preq}'")
                    missing_diffs = VALID_DIFFICULTIES - diffs
                    if missing_diffs:
                        errors.append(f"{lid}: worksheet missing difficulty tier(s): {sorted(missing_diffs)}")

            courses.append(c)

    # Validate prerequisite_course_ids
    for c in courses:
        for pcid in c.get("prerequisite_course_ids") or []:
            if pcid not in seen_course_ids:
                errors.append(f"{c['course_id']}: unknown prerequisite_course_id '{pcid}'")

    if errors:
        msg = "Course validation failed:\n" + "\n".join(f"  - {e}" for e in errors[:50])
        if len(errors) > 50:
            msg += f"\n  ... and {len(errors) - 50} more error(s)"
        raise ValueError(msg)

    return courses


def write_courses_export(courses: list[dict]) -> None:
    if not courses:
        return
    EXPORTS_DIR.mkdir(parents=True, exist_ok=True)
    total_lessons = sum(len(c["lessons"]) for c in courses)
    total_problems = sum(len(lsn["worksheet"]["problems"]) for c in courses for lsn in c["lessons"])
    by_level = Counter(c["course_level"] for c in courses)

    lines = [
        "# MathDB Guided Courses & Worksheets",
        "",
        f"- **Curated Courses:** {len(courses)}",
        f"- **Total Lessons:** {total_lessons}",
        f"- **Total Worksheet Problems (with hints & worked solutions):** {total_problems}",
        f"- **Levels:** " + ", ".join(f"`{lv}` ({by_level.get(lv, 0)})" for lv in ("foundations", "undergraduate", "graduate", "research_frontier")),
        "",
        "## Prerequisite Progression Graph (Mermaid)",
        "",
        "```mermaid",
        "graph LR",
    ]
    for c in courses:
        label = c["title"].replace('"', "'")
        lines.append(f'    {c["course_id"].replace("-", "_")}["{label}"]')
    for c in courses:
        for p in c.get("prerequisite_course_ids") or []:
            lines.append(f'    {p.replace("-", "_")} --> {c["course_id"].replace("-", "_")}')
    lines += [
        "```",
        "",
        "## Course Catalog",
        "",
        "| Course ID | Title | Field | Level | Hours | Lessons | Problems |",
        "|---|---|---|---|---:|---:|---:|",
    ]
    for c in courses:
        pc = sum(len(lsn["worksheet"]["problems"]) for lsn in c["lessons"])
        fld = "Cross-Field" if c["primary_field"] == "Cross-Field" else FIELD_SHORT.get(c["primary_field"], c["primary_field"])
        lines.append(
            f"| `{c['course_id']}` | **{c['title']}** | {fld} | `{c['course_level']}` | "
            f"{c['estimated_hours']} | {len(c['lessons'])} | {pc} |"
        )
    lines += [
        "",
        "## Lesson Illustration Types",
        "",
        "Each lesson ships with a declarative `illustration` spec rendered natively in the Flutter app via themed `CustomPaint` canvases (`concept_graph`, `number_line`, `function_plot`, `commutative_flow`, `step_ladder`, `geometric_sketch`).",
        "",
    ]
    for c in courses:
        lines += [f"### {c['title']} (`{c['course_id']}`)", ""]
        for lsn in c["lessons"]:
            ill = lsn["illustration"]
            ws = lsn["worksheet"]
            lines.append(
                f"{lsn['order_index']}. **{lsn['title']}** (`{lsn['lesson_id']}`, {lsn['estimated_minutes']} min). "
                f"Illustration: *{ill['title']}* (`{ill['diagram_type']}`) · "
                f"Worksheet: {len(ws['problems'])} problems"
            )
        lines.append("")

    (EXPORTS_DIR / "COURSES.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def write_verification_report() -> None:
    EXPORTS_DIR.mkdir(parents=True, exist_ok=True)
    ent_rows = []
    br_rows = []
    ent_tot = ent_ver = ent_rej = 0
    br_tot = br_ver = br_rej = 0
    all_failures = []

    for rp in sorted(CURATION_DIR.glob("*.json.verification_report.json")):
        stem = rp.name[:-len(".json.verification_report.json")]
        d = json.loads(rp.read_text(encoding="utf-8"))
        tot = d.get("total_input_records", 0)
        ver = d.get("verified_records", 0)
        rej = d.get("rejected_records", 0)
        pct = (ver / tot * 100) if tot else 0.0
        if stem.startswith("bridges_"):
            br_tot += tot
            br_ver += ver
            br_rej += rej
            br_rows.append((stem, ver, tot, rej, pct))
        else:
            ent_tot += tot
            ent_ver += ver
            ent_rej += rej
            ent_rows.append((stem, ver, tot, rej, pct))
        for f in d.get("failures", []):
            rec = f.get("record") or {}
            all_failures.append((stem, rec.get("entry_id") or rec.get("bridge_id") or f.get("record_index"), f.get("reason", "")))

    ep = (ent_ver / ent_tot * 100) if ent_tot else 0.0
    bp = (br_ver / br_tot * 100) if br_tot else 0.0
    lines = [
        "# MathDB Deterministic Provenance Verification Report",
        "",
        f"- **Entity Records Verified:** {ent_ver} / {ent_tot} (**{ep:.2f}%**), **{ent_rej} rejected**",
        f"- **Curated Bridges Verified:** {br_ver} / {br_tot} (**{bp:.2f}%**), **{br_rej} rejected**",
        f"- **Total Verified Files:** {len(ent_rows)} paper files + {len(br_rows)} bridge files",
        "",
        "## Curated Bridge Files",
        "| Cluster File | Verified | Total | Rejected | Pass Rate |",
        "|---|---:|---:|---:|---:|",
    ]
    for stem, ver, tot, rej, pct in br_rows:
        lines.append(f"| `{stem}.json` | {ver} | {tot} | {rej} | {pct:.1f}% |")

    lines += [
        "",
        "## Paper Files",
        "| Paper Stem | Verified | Total | Rejected | Pass Rate |",
        "|---|---:|---:|---:|---:|",
    ]
    for stem, ver, tot, rej, pct in ent_rows:
        lines.append(f"| `{stem}.json` | {ver} | {tot} | {rej} | {pct:.1f}% |")

    if all_failures:
        lines += ["", "## Remaining Rejected Records", "| File | Record ID | Reason |", "|---|---|---|"]
        for stem, rid, reason in all_failures:
            rs = reason.replace("|", "\\|").replace("\n", " ")[:180]
            lines.append(f"| `{stem}.json` | `{rid}` | {rs} |")
    else:
        lines += ["", "## Remaining Rejected Records", "", "None — 100% of entity records and curated bridges passed deterministic provenance verification."]

    (EXPORTS_DIR / "VERIFICATION_REPORT.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    registry = json.loads(REGISTRY_PATH.read_text(encoding="utf-8"))
    raw_records: list[dict] = []
    dropped: list[tuple[str, str]] = []
    paper_entry_counts: dict[str, int] = defaultdict(int)

    json_files = sorted(glob.glob(str(CURATION_DIR / "*.json")))
    entity_files = 0
    for path_str in json_files:
        bn = os.path.basename(path_str)
        if bn.endswith(".raw.json") or bn.endswith(".verification_report.json") or bn.startswith("bridges_"):
            continue
        entity_files += 1
        try:
            data = json.loads(pathlib.Path(path_str).read_text(encoding="utf-8"))
        except Exception as exc:
            dropped.append((bn, f"JSON parse error: {exc}"))
            continue
        if isinstance(data, dict) and isinstance(data.get("answer"), list):
            data = data["answer"]
        if not isinstance(data, list):
            dropped.append((bn, "top-level JSON is not a list"))
            continue
        for rec in data:
            ok, err, cleaned = validate_record(rec, bn)
            if not ok:
                dropped.append((f"{bn}:{rec.get('entry_id', '?') if isinstance(rec, dict) else '?'}", err or "invalid"))
                continue
            raw_records.append(cleaned)
            paper_entry_counts[cleaned["source_paper_id"]] += 1

    MERGED_OUT.write_text(
        json.dumps({"status": "completed", "answer": raw_records}, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )

    # Sort newest paper first so modern status/resolutions win
    paper_year = {r["paper_id"]: (r.get("year") or 0) for r in registry}
    sorted_records = sorted(
        raw_records,
        key=lambda r: (paper_year.get(r["source_paper_id"], 0), r["source_paper_id"], r["entry_id"]),
        reverse=True,
    )

    dedup_entries: list[dict] = []
    name_idx: dict[str, int] = {}
    alias_idx: dict[str, list[int]] = defaultdict(list)
    used_ids: set[str] = set()

    def register_aliases(pos: int, entry: dict) -> None:
        for al in entry["aliases"]:
            ak = norm_key(al)
            if len(ak) >= 8 and pos not in alias_idx[ak]:
                alias_idx[ak].append(pos)

    for rec in sorted_records:
        nk = norm_key(rec["name"])
        rec_fam = type_family(rec["entry_type"])
        rec_pid = rec["source_paper_id"]
        match_pos: int | None = None
        if nk in name_idx:
            match_pos = name_idx[nk]
        else:
            if len(nk) >= 8 and nk in alias_idx:
                for pos in alias_idx[nk]:
                    cand = dedup_entries[pos]
                    if cand["source_paper_id"] != rec_pid and type_family(cand["entry_type"]) == rec_fam:
                        match_pos = pos
                        break
            if match_pos is None:
                for al in rec["aliases"]:
                    ak = norm_key(al)
                    if len(ak) >= 8 and ak in name_idx:
                        pos = name_idx[ak]
                        cand = dedup_entries[pos]
                        if cand["source_paper_id"] != rec_pid and type_family(cand["entry_type"]) == rec_fam:
                            match_pos = pos
                            break
        if match_pos is not None:
            merged = merge_pair(dedup_entries[match_pos], rec)
            dedup_entries[match_pos] = merged
            register_aliases(match_pos, merged)
        else:
            eid = rec["entry_id"]
            if eid in used_ids:
                i = 2
                while f"{eid}-{i}" in used_ids:
                    i += 1
                rec = dict(rec)
                rec["entry_id"] = f"{eid}-{i}"
            used_ids.add(rec["entry_id"])
            pos = len(dedup_entries)
            dedup_entries.append(rec)
            if nk:
                name_idx[nk] = pos
            register_aliases(pos, rec)

    DATASET_OUT.write_text(
        json.dumps({"status": "completed", "answer": dedup_entries}, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )

    # 4-stage relation resolution
    resolver = RelationResolver(dedup_entries)
    resolved_relations: list[tuple[str, str, str | None, str]] = []
    rel_methods: Counter = Counter()
    for e in dedup_entries:
        for rel in e["related_entries"]:
            tid, method = resolver.resolve(rel, e["entry_id"], e["primary_field"])
            resolved_relations.append((e["entry_id"], rel, tid, method))
            rel_methods[method] += 1

    # Load curated bridges + derive cross-field auto bridges
    entries_by_id = {e["entry_id"]: e for e in dedup_entries}
    curated_bridges, b_dropped = load_curated_bridges(entries_by_id)
    dropped.extend(b_dropped)
    auto_bridges = derive_auto_bridges(dedup_entries, resolved_relations, curated_bridges)
    all_bridges = curated_bridges + auto_bridges

    # Viewer bridges.json: curated + resolved_relation (clean, high-signal, with full provenance)
    viewer_bridges = [b for b in all_bridges if b["origin"] in {"curated", "resolved_relation"}]
    BRIDGES_OUT.write_text(
        json.dumps({"status": "completed", "answer": viewer_bridges}, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )

    # Load and strictly validate curated courses (if present)
    paper_ids_set = {r["paper_id"] for r in registry}
    bridges_by_id = {b["bridge_id"]: b for b in all_bridges}
    courses = load_and_validate_courses(entries_by_id, bridges_by_id, paper_ids_set)
    if courses:
        COURSES_OUT.write_text(
            json.dumps({"status": "completed", "answer": courses}, indent=2, ensure_ascii=False),
            encoding="utf-8",
        )

    build_sqlite(dedup_entries, resolved_relations, all_bridges, registry, dict(paper_entry_counts), courses)
    write_exports(dedup_entries, all_bridges, registry, dict(paper_entry_counts), dropped, rel_methods)
    write_courses_export(courses)
    write_verification_report()

    total_rel = sum(rel_methods.values())
    res_rel = total_rel - rel_methods.get("unresolved", 0)
    total_lessons = sum(len(c["lessons"]) for c in courses)
    total_problems = sum(len(lsn["worksheet"]["problems"]) for c in courses for lsn in c["lessons"])
    print(f"Entity files scanned: {entity_files}")
    print(f"Valid raw records: {len(raw_records)}")
    print(f"Deduplicated entries: {len(dedup_entries)}")
    print(f"Relations resolved: {res_rel}/{total_rel} ({res_rel/max(total_rel,1)*100:.1f}%) -> {dict(rel_methods)}")
    print(f"Bridges: total={len(all_bridges)} (curated={len(curated_bridges)}, auto={len(auto_bridges)})")
    print(f"Courses: {len(courses)} courses, {total_lessons} lessons, {total_problems} worksheet problems")
    print(f"Dropped records: {len(dropped)}")
    if dropped:
        for who, why in dropped[:15]:
            print(f"  DROP {who}: {why}")


if __name__ == "__main__":
    main()
