#!/usr/bin/env python3
"""Run deterministic provenance verification (verify_provenance.py) across
all 72 curated entity paper files and 4 curated bridge files."""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import pathlib
import shutil
import subprocess
import sys

WORKSPACE = pathlib.Path("/home/peter/mathdb")
CURATION_DIR = WORKSPACE / "curation_outputs"
DOWNLOADS_DIR = WORKSPACE / "data" / "downloads"
VERIFY_SCRIPT = pathlib.Path(
    "/home/peter/.gemini/config/plugins/scientific-literature/skills/dataset_curator/scripts/verify_provenance.py"
)


def verify_one(stem: str, is_bridge: bool) -> tuple[str, bool, str]:
    out_json = CURATION_DIR / f"{stem}.json"
    raw_json = CURATION_DIR / f"{stem}.raw.json"
    if not raw_json.exists():
        if not out_json.exists():
            return stem, False, f"Missing input: {out_json}"
        shutil.copy2(out_json, raw_json)

    paper_dir = WORKSPACE if is_bridge else (DOWNLOADS_DIR / stem)
    cmd = [
        "uv", "run", str(VERIFY_SCRIPT),
        "--input-json", str(raw_json),
        "--output-json", str(out_json),
        "--paper-directory", str(paper_dir),
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        err = (proc.stderr or proc.stdout).strip().splitlines()[-3:]
        return stem, False, f"rc={proc.returncode}: {' | '.join(err)}"
    return stem, True, (proc.stdout.strip().splitlines()[-1] if proc.stdout.strip() else "ok")


def print_summary() -> None:
    ent_tot = ent_ver = ent_rej = 0
    br_tot = br_ver = br_rej = 0
    ent_bad: list[tuple[int, str, int, int]] = []
    br_bad: list[tuple[int, str, int, int]] = []

    for rp in sorted(CURATION_DIR.glob("*.json.verification_report.json")):
        stem = rp.name[:-len(".json.verification_report.json")]
        d = json.loads(rp.read_text(encoding="utf-8"))
        tot = d.get("total_input_records", 0)
        ver = d.get("verified_records", 0)
        rej = d.get("rejected_records", 0)
        if stem.startswith("bridges_"):
            br_tot += tot
            br_ver += ver
            br_rej += rej
            if rej > 0:
                br_bad.append((rej, stem, ver, tot))
        else:
            ent_tot += tot
            ent_ver += ver
            ent_rej += rej
            if rej > 0:
                ent_bad.append((rej, stem, ver, tot))

    print("\n=== AGGREGATE VERIFICATION SUMMARY ===")
    ep = (ent_ver / ent_tot * 100) if ent_tot else 0.0
    bp = (br_ver / br_tot * 100) if br_tot else 0.0
    print(f"Entities: {ent_ver}/{ent_tot} verified ({ep:.1f}%), {ent_rej} rejected")
    print(f"Bridges:  {br_ver}/{br_tot} verified ({bp:.1f}%), {br_rej} rejected")

    ent_bad.sort(reverse=True)
    if ent_bad:
        print(f"\nEntity files with rejections ({len(ent_bad)} files):")
        for rej, stem, ver, tot in ent_bad:
            print(f"  {stem:22s}: {ver:2d}/{tot:2d} verified ({rej} rejected)")

    br_bad.sort(reverse=True)
    if br_bad:
        print(f"\nBridge files with rejections ({len(br_bad)} files):")
        for rej, stem, ver, tot in br_bad:
            print(f"  {stem:32s}: {ver:2d}/{tot:2d} verified ({rej} rejected)")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*", help="Only verify these file stems (without .json).")
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--summary-only", action="store_true")
    args = ap.parse_args()

    if args.summary_only:
        print_summary()
        return

    # Warm up uv environment once synchronously so parallel workers don't contend on install
    warm = subprocess.run(["uv", "run", str(VERIFY_SCRIPT), "--help"], capture_output=True, text=True)
    if warm.returncode != 0:
        print(warm.stderr, file=sys.stderr)
        raise SystemExit(f"Warmup failed with rc={warm.returncode}")

    targets: list[tuple[str, bool]] = []
    if args.only:
        for s in args.only:
            st = s[:-5] if s.endswith(".json") else s
            targets.append((st, st.startswith("bridges_")))
    else:
        for p in sorted(CURATION_DIR.glob("*.json")):
            bn = p.name
            if bn.endswith(".raw.json") or bn.endswith(".verification_report.json"):
                continue
            stem = bn[:-5]
            targets.append((stem, stem.startswith("bridges_")))

    print(f"Verifying {len(targets)} files with max_workers={args.workers}...")
    ok_cnt = 0
    fail_cnt = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        futs = {ex.submit(verify_one, stem, is_br): stem for stem, is_br in targets}
        for i, fut in enumerate(concurrent.futures.as_completed(futs), 1):
            stem, ok, msg = fut.result()
            if ok:
                ok_cnt += 1
            else:
                fail_cnt += 1
                print(f"  [ERROR] {stem}: {msg}")
            if i % 10 == 0 or i == len(targets):
                print(f"  Progress: {i}/{len(targets)} files done (ok={ok_cnt}, err={fail_cnt})")

    print_summary()


if __name__ == "__main__":
    main()
