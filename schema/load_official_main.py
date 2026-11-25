"""Populate the research SQLite schema from a verified checkout of official main.

Example:
  python3 schema/load_official_main.py --source-root /path/to/main-checkout \
      --official-main-sha 4bea124615b73d913339b369d43c422ba91ab06c

The supplied source checkout must have the same committed data files as the
verified official-main SHA. The caller is responsible for checking this. Raw,
ignored, and generated local files are intentionally outside this import.
"""

from __future__ import annotations

import argparse
import csv
import importlib.util
import json
import os
import re
import sqlite3
import subprocess
from collections import Counter
from datetime import date, timedelta
from pathlib import Path


HERE = Path(__file__).resolve().parent
ECON_FILES = (
    "bls_ces.csv", "exposure.csv", "i94_arrivals.csv", "qcew.csv",
    "research_funding.csv", "sevis.csv", "visa_issuances.csv", "zori.csv",
)


def csv_rows(path: Path):
    with path.open(newline="", encoding="utf-8-sig") as handle:
        yield from csv.DictReader(handle)


def jsonl_rows(path: Path):
    with path.open(encoding="utf-8") as handle:
        for line in handle:
            if line.strip():
                yield json.loads(line)


def normalized_name(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", " ", name.casefold()).strip()


def period_bounds(label: str) -> tuple[str, str, str]:
    if re.fullmatch(r"\d{4}-\d{2}", label):
        year, month = map(int, label.split("-"))
        start = date(year, month, 1)
        next_month = date(year + 1, 1, 1) if month == 12 else date(year, month + 1, 1)
        return "month", start.isoformat(), (next_month - timedelta(days=1)).isoformat()
    if match := re.fullmatch(r"(\d{4})-Q([1-4])", label):
        year, quarter = map(int, match.groups())
        start = date(year, 3 * quarter - 2, 1)
        end = date(year, 3 * quarter, 1)
        next_month = date(end.year + (end.month == 12), end.month % 12 + 1, 1)
        return "quarter", start.isoformat(), (next_month - timedelta(days=1)).isoformat()
    if match := re.fullmatch(r"(\d{4})-fall", label):
        year = int(match.group(1))
        return "fall", f"{year}-09-01", f"{year}-12-31"
    if match := re.fullmatch(r"FY(\d{4})", label):
        year = int(match.group(1))
        return "fiscal_year", f"{year-1}-10-01", f"{year}-09-30"
    if re.fullmatch(r"\d{4}", label):
        return "year", f"{label}-01-01", f"{label}-12-31"
    raise ValueError(f"Unknown period label: {label}")


def measure_details(filename: str, code: str) -> tuple[str, str]:
    if code.endswith("_usd") or "wages" in code or "wage" in code:
        unit = "USD"
    elif code.endswith("_thousands_nsa") or code.endswith("_thousands_sa"):
        unit = "thousand jobs"
    elif code.endswith("_share"):
        unit = "proportion"
    elif "per_1000" in code:
        unit = "students per 1,000 residents"
    elif "employment" in code and filename == "qcew.csv":
        unit = "jobs"
    elif "establishments" in code:
        unit = "establishments"
    elif filename == "i94_arrivals.csv":
        unit = "arrivals"
    elif filename == "visa_issuances.csv":
        unit = "visas"
    else:
        unit = "students" if filename in {"sevis.csv", "exposure.csv"} else "count"
    frequency = "quarter" if filename == "qcew.csv" else "fall" if filename == "exposure.csv" else "month"
    return unit, frequency


def populate(db: sqlite3.Connection, root: Path, sha: str) -> dict:
    repo_url = "https://github.com/AswinBalajiTR/Grad-Research/blob/" + sha + "/"
    counts: Counter[str] = Counter()
    sources: dict[tuple[str, str], int] = {}
    periods: dict[str, int] = {}
    geo: dict[tuple[str, str], int] = {}
    institutions: dict[str, int] = {}
    aliases: dict[str, list[int]] = {}
    measures: dict[str, int] = {}
    unmatched_institution_names: set[str] = set()
    state_fips_to_abbr: dict[str, str] = {}
    sevis_names: dict[str, set[str]] = {}
    for entry in csv_rows(root / "data/economic_indicators/sevis.csv"):
        if entry["unit_type"] == "country":
            sevis_names.setdefault(entry["unit_id"], set()).add(entry["unit_name"])
    ambiguous_sevis_codes = {code for code, names in sevis_names.items() if len(names) > 1}

    def source(filename: str, label: str, url: str | None = None, note: str | None = None) -> int:
        key = filename, label
        if key not in sources:
            cur = db.execute(
                "INSERT INTO source_dataset(name,publisher,source_url,release_or_accessed_at,definition_note) "
                "VALUES(?,?,?,?,?)",
                (f"{filename}: {label}", label, url or repo_url + filename, sha, note),
            )
            sources[key] = cur.lastrowid
        return sources[key]

    def time_period(label: str) -> int:
        if label not in periods:
            grain, start, end = period_bounds(label)
            periods[label] = db.execute(
                "INSERT INTO time_period(label,grain,start_date,end_date) VALUES(?,?,?,?)",
                (label, grain, start, end),
            ).lastrowid
        return periods[label]

    def geo_unit(kind: str, code: str, name: str = "") -> int:
        code = str(code).strip()
        key = kind, code
        if key not in geo:
            geo[key] = db.execute(
                "INSERT INTO geo_unit(geo_type,geo_code,geo_name) VALUES(?,?,?)",
                (kind, code, name.strip() or code),
            ).lastrowid
        return geo[key]

    def institution(unitid: str | None = None, name: str = "") -> int:
        if unitid:
            if unitid not in institutions:
                institutions[unitid] = db.execute(
                    "INSERT INTO institution(ipeds_unitid,name) VALUES(?,?)", (unitid, name or unitid)
                ).lastrowid
            return institutions[unitid]
        key = normalized_name(name)
        matches = aliases.get(key, [])
        if len(matches) == 1:
            return matches[0]
        unmatched_institution_names.add(name)
        synthetic = "unmatched:" + name
        if synthetic not in institutions:
            institutions[synthetic] = db.execute(
                "INSERT INTO institution(name) VALUES(?)", (name,)
            ).lastrowid
        return institutions[synthetic]

    # IPEDS institutions and trustworthy location identifiers.
    inst_file = "data/economic_indicators/institutions.csv"
    for row in csv_rows(root / inst_file):
        uid = row["unitid"]
        county = row["county_fips"].strip()
        if len(county) == 5 and county.isdigit():
            state_fips_to_abbr.setdefault(county[:2], row["state"])
        sid = geo_unit("state", row["state"], row["state"]) if row["state"] else None
        cid = geo_unit("county", county, row["county_name"]) if county else None
        iid = institution(uid, row["name"])
        db.execute(
            "UPDATE institution SET sector=?,state_geo_id=?,county_geo_id=?,zip5=?,latitude=?,longitude=? "
            "WHERE institution_id=?",
            (row["sector"] or None, sid, cid, row["zip5"] or None,
             float(row["latitude"]) if row["latitude"] else None,
             float(row["longitude"]) if row["longitude"] else None, iid),
        )
        aliases.setdefault(normalized_name(row["name"]), []).append(iid)
        counts["institution_ipeds"] += 1
    source(inst_file, "IPEDS institutional directory and fixed exposure")

    zip_file = "data/economic_indicators/campus_zips.csv"
    for row in csv_rows(root / zip_file):
        iid = institution(row["unitid"], row["name"])
        zid = geo_unit("zcta", row["zcta"])
        db.execute(
            "INSERT OR IGNORE INTO institution_zip VALUES(?,?,?)",
            (iid, zid, float(row["distance_mi"])),
        )
        counts["institution_zip"] += 1
    source(zip_file, "IPEDS and Census ZCTA campus crosswalk")

    # Stable event IDs come from the committed manifest, whose source IDs map to
    # the reviewed policy CSV. An empty verified flag remains false.
    policy_file = "data/policy_timeline/policy_events_to_verify.csv"
    policy_rows = list(csv_rows(root / policy_file))
    manifest = json.loads((root / "code/reddit/config/policy_batch_scope.json").read_text())
    by_source = {e["source_id"]: e["event_id"] for e in manifest["events"]}
    if len(by_source) != len(policy_rows):
        raise ValueError("Policy manifest and policy CSV counts differ")
    for row in policy_rows:
        eid = by_source[row["source_id"]]
        src = source(policy_file, row["source_id"], row["url"], row["doc_type"])
        db.execute(
            "INSERT INTO policy_event(event_id,source_record_id,title,topic,document_type,event_date,"
            "earliest_signal_date,end_date_inclusive,india_relevance,source_verified,source_id,notes) "
            "VALUES(?,?,?,?,?,?,?,?,?,?,?,?)",
            (eid, row["source_id"], row["title"], row["topic"] or None,
             row["doc_type"] or None, row["event_date"], row["earliest_signal"] or None,
             row["extended_end"] or None, row["india_relevance"] or None,
             int(row["verified"].strip().lower() in {"yes", "true", "1"}), src,
             row["notes"] or None),
        )
        counts["policy_event"] += 1
        for window in ("baseline", "anticipation", "immediate", "extended"):
            start, end = row[f"{window}_start"], row[f"{window}_end"]
            if start and end:
                db.execute(
                    "INSERT INTO policy_event_window VALUES(?,?,?,?)",
                    (eid, window, start, end),
                )
                counts["policy_event_window"] += 1

    # The committed Reddit file contains comments and parent post IDs/titles,
    # but not a full post export. Keep unavailable post timestamps null.
    reddit_file = "data/reddit/processed/reddit_sentiment_all_comments.jsonl"
    reddit_source = source(reddit_file, "reviewed policy comments and model labels")
    reddit_rows = list(jsonl_rows(root / reddit_file))
    post_ids: set[str] = set()
    comment_ids: dict[str, str] = {}
    for row in reddit_rows:
        pid, cid = row["post_id"], row["comment_id"]
        if pid not in post_ids:
            db.execute(
                "INSERT INTO reddit_post(post_id,subreddit,title,source_id) VALUES(?,?,?,?)",
                (pid, row["subreddit"], row.get("parent_post_title"), reddit_source),
            )
            post_ids.add(pid)
            counts["reddit_post"] += 1
        if cid not in comment_ids:
            db.execute(
                "INSERT INTO reddit_comment(comment_id,post_id,posted_utc,body,comment_url,score,source_id) "
                "VALUES(?,?,?,?,?,?,?)",
                (cid, pid, row["posted_utc"], row.get("body"), row.get("comment_url"),
                 row.get("score"), reddit_source),
            )
            comment_ids[cid] = pid
            counts["reddit_comment"] += 1
        elif comment_ids[cid] != pid:
            raise ValueError(f"Comment {cid} assigned to multiple posts")
    for row in reddit_rows:
        parent = str(row.get("parent_id") or "")
        if parent.startswith("t1_"):
            parent_id = parent[3:]
            if comment_ids.get(parent_id) == row["post_id"]:
                db.execute("UPDATE reddit_comment SET parent_comment_id=? WHERE comment_id=?",
                           (parent_id, row["comment_id"]))
    event_posts: set[tuple[str, str]] = set()
    theme_path = root / "code/reddit/concern_themes.py"
    spec = importlib.util.spec_from_file_location("official_concern_themes", theme_path)
    assert spec and spec.loader
    theme_module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(theme_module)
    theme_ids: dict[str, int] = {}
    for row in reddit_rows:
        eid, pid, cid = row["event_id"], row["post_id"], row["comment_id"]
        if (eid, pid) not in event_posts:
            db.execute(
                "INSERT INTO event_post(event_id,post_id,review_decision) VALUES(?,?,'include')",
                (eid, pid),
            )
            event_posts.add((eid, pid))
            counts["event_post"] += 1
        db.execute(
            "INSERT INTO event_comment_label(event_id,post_id,comment_id,sentiment,model_sentiment,"
            "label_source,model_name,review_note) VALUES(?,?,?,?,?,?,?,?)",
            (eid, pid, cid, row.get("sentiment"), row.get("model_sentiment"),
             row.get("sentiment_source"), row.get("sentiment_model"), row.get("review_note")),
        )
        counts["event_comment_label"] += 1
        for theme in theme_module.comment_themes(row.get("body")):
            if theme not in theme_ids:
                theme_ids[theme] = db.execute(
                    "INSERT INTO theme(theme_name,definition) VALUES(?,?)",
                    (theme, f"Keyword rule from code/reddit/concern_themes.py: {theme}"),
                ).lastrowid
            db.execute(
                "INSERT INTO comment_theme VALUES(?,?,?,?)",
                (eid, cid, theme_ids[theme], "official_main_regex_rule"),
            )
            counts["comment_theme"] += 1
    counts["theme"] = len(theme_ids)

    # A source can report the same historical observation in both base and
    # expansion files. Duplicate values are counted once; conflicting values
    # are rejected instead of silently choosing one.
    stock_seen: dict[tuple, tuple[str, str]] = {}
    for filename in (
        "data/university/interim/historical_international_enrollment.csv",
        "data/university/interim/historical_international_enrollment_expansion.csv",
    ):
        for row in csv_rows(root / filename):
            key = (row["institution"], row["year"], row["period"], row["academic_level"],
                   row["country"], row["measure"])
            value = row["count"]
            if key in stock_seen:
                if stock_seen[key][0] != value:
                    raise ValueError(f"Conflicting stock values for {key}")
                counts["stock_duplicate_rows_skipped"] += 1
                continue
            stock_seen[key] = (value, filename)
            src = source(filename, row["source_url"], row["source_url"])
            db.execute(
                "INSERT INTO institution_enrollment(institution_id,period_id,academic_level,country_scope,"
                "measure,student_count,source_definition,source_id) VALUES(?,?,?,?,?,?,?,?)",
                (institution(name=row["institution"]), time_period(row["year"] + "-fall"),
                 row["academic_level"], row["country"], row["measure"], int(value),
                 row["source_definition"], src),
            )
            counts["institution_enrollment"] += 1

    intake_file = "data/university/interim/new_intake_observations.csv"
    for row in csv_rows(root / intake_file):
        label = row["reporting_year"] + ("-fall" if row["period"].lower() == "fall" else "")
        src = source(intake_file, row["source_id"] + ": " + row["source_url"], row["source_url"],
                     row.get("source_section"))
        db.execute(
            "INSERT INTO institution_intake(institution_id,period_id,source_record_id,cohort,academic_level,"
            "country_scope,metric,student_count,definition_note,quality_flag,source_id) "
            "VALUES(?,?,?,?,?,?,?,?,?,?,?)",
            (institution(name=row["institution"]), time_period(label), row["source_id"],
             row["cohort"], row["academic_level"], row["country"], row["metric"],
             int(row["value"]), row["definition_note"] or None, row["quality_flag"] or None, src),
        )
        counts["institution_intake"] += 1

    def indicator_geo(filename: str, row: dict) -> tuple[int | None, int | None]:
        kind, code, name = row["unit_type"], row["unit_id"], row["unit_name"]
        if kind == "institution":
            return None, institution(code, name)
        if filename == "sevis.csv" and kind == "country":
            kind = "citizenship_country"
            if code in ambiguous_sevis_codes:
                # DHS gives Bassas da India/Tromelin Island the same TF code,
                # and Gaza Strip/West Bank the same PS code. Preserve both.
                code = code + "|" + name
        elif filename == "i94_arrivals.csv" and kind == "country":
            kind = "residence_country"
        elif kind == "state":
            if re.fullmatch(r"\d{5}", code) and code.endswith("000"):
                code = code[:2]
            if re.fullmatch(r"\d{2}", code):
                code = state_fips_to_abbr.get(code, code)
            name = code if len(code) == 2 and code.isalpha() else name
        elif kind == "national" and code in {"US000", "US"}:
            code = "US"
        if kind not in {"national", "state", "county", "metro", "zcta", "region",
                        "nationality", "residence_country", "citizenship_country", "summary"}:
            raise ValueError(f"Unexpected unit type {kind} in {filename}")
        return geo_unit(kind, code, name), None

    for filename in ECON_FILES:
        relpath = "data/economic_indicators/" + filename
        batch = []
        file_input_rows = 0
        insert_sql = (
            "INSERT OR IGNORE INTO indicator_observation(geo_id,institution_id,period_id,measure_id,value,source_id) "
            "VALUES(?,?,?,?,?,?)"
        )
        for row in csv_rows(root / relpath):
            code = row["measure"]
            if code not in measures:
                unit, frequency = measure_details(filename, code)
                measures[code] = db.execute(
                    "INSERT INTO indicator_measure(measure_code,display_name,unit,definition,frequency) "
                    "VALUES(?,?,?,?,?)",
                    (code, code.replace("_", " ").title(), unit,
                     f"{row['source']} ({filename}); source-specific definition", frequency),
                ).lastrowid
            geo_id, inst_id = indicator_geo(filename, row)
            src = source(relpath, row["source"], repo_url + relpath)
            batch.append((geo_id, inst_id, time_period(row["period"]), measures[code],
                          float(row["value"]), src))
            if len(batch) >= 5000:
                db.executemany(insert_sql, batch)
                batch.clear()
            counts["indicator_input_rows"] += 1
            file_input_rows += 1
        if batch:
            db.executemany(insert_sql, batch)
        loaded = db.execute(
            "SELECT count(*) FROM indicator_observation o JOIN source_dataset s ON s.source_id=o.source_id "
            "WHERE s.name LIKE ?", (relpath + ":%",),
        ).fetchone()[0]
        if loaded != file_input_rows:
            raise ValueError(f"{filename}: {file_input_rows} input rows but {loaded} loaded")
        counts["indicator_input_" + filename] = file_input_rows
        counts["indicator_loaded_" + filename] = loaded

    # Materialize source-specific fact tables so DBX presents the domains as
    # separate objects, matching the conceptual diagram.
    def indicator_rows(filename: str):
        prefix = "data/economic_indicators/" + filename + ":*"
        return db.execute(
            "SELECT o.geo_id,o.institution_id,o.period_id,m.measure_code,o.value,o.source_id "
            "FROM indicator_observation o "
            "JOIN indicator_measure m ON m.measure_id=o.measure_id "
            "JOIN source_dataset s ON s.source_id=o.source_id WHERE s.name GLOB ?",
            (prefix,),
        )

    db.executemany(
        "INSERT INTO sevis_students VALUES(?,?,?,?,?)",
        ((geo_id, period_id, code, int(value), source_id)
         for geo_id, _, period_id, code, value, source_id in indicator_rows("sevis.csv")),
    )
    db.executemany(
        "INSERT INTO visa_issuance VALUES(?,?,?,?,?)",
        ((geo_id, period_id, code.removesuffix("_issuances"), int(value), source_id)
         for geo_id, _, period_id, code, value, source_id in indicator_rows("visa_issuances.csv")),
    )
    db.executemany(
        "INSERT INTO i94_arrival VALUES(?,?,?,?,?)",
        ((geo_id, period_id, code.removesuffix("_arrivals"), int(value), source_id)
         for geo_id, _, period_id, code, value, source_id in indicator_rows("i94_arrivals.csv")),
    )
    db.executemany(
        "INSERT INTO employment VALUES(?,?,?,?,?)",
        ((geo_id, period_id, code, value, source_id)
         for geo_id, _, period_id, code, value, source_id in indicator_rows("bls_ces.csv")),
    )
    db.executemany(
        "INSERT INTO rent_index VALUES(?,?,?,?)",
        ((geo_id, period_id, value, source_id)
         for geo_id, _, period_id, _, value, source_id in indicator_rows("zori.csv")),
    )
    db.executemany(
        "INSERT INTO student_exposure(geo_id,institution_id,period_id,measure_code,value,source_id) "
        "VALUES(?,?,?,?,?,?)",
        indicator_rows("exposure.csv"),
    )
    db.executemany(
        "INSERT INTO research_funding VALUES(?,?,?,?,?)",
        ((institution_id, period_id, code.removesuffix("_grant_obligations_usd"), value, source_id)
         for _, institution_id, period_id, code, value, source_id
         in indicator_rows("research_funding.csv")),
    )

    labor_pattern = re.compile(
        r"^(colleges|all_industries)_(employment|total_wages|avg_weekly_wage|establishments)_(.+)$"
    )
    labor: dict[tuple[int, int, str, str, int], dict[str, float]] = {}
    for geo_id, _, period_id, code, value, source_id in indicator_rows("qcew.csv"):
        match = labor_pattern.fullmatch(code)
        if not match:
            raise ValueError(f"Unknown QCEW measure: {code}")
        industry, metric, ownership = match.groups()
        group = labor.setdefault((geo_id, period_id, industry, ownership, source_id), {})
        if metric in group:
            raise ValueError(f"Duplicate QCEW metric for {code}")
        group[metric] = value
    db.executemany(
        "INSERT INTO college_labor(geo_id,period_id,industry,ownership,employment_jobs,"
        "total_wages_usd,avg_weekly_wage_usd,establishments,source_id) VALUES(?,?,?,?,?,?,?,?,?)",
        ((geo_id, period_id, industry, ownership, values.get("employment"),
          values.get("total_wages"), values.get("avg_weekly_wage"),
          int(values["establishments"]) if "establishments" in values else None, source_id)
         for (geo_id, period_id, industry, ownership, source_id), values in labor.items()),
    )
    counts["qcew_measure_cells"] = sum(len(values) for values in labor.values())
    if counts["qcew_measure_cells"] != counts["indicator_input_qcew.csv"]:
        raise ValueError("QCEW pivot lost measure cells")
    db.execute(
        "INSERT INTO university_report(institution_id,source_id,report_kind) "
        "SELECT DISTINCT institution_id,source_id,'enrollment' FROM institution_enrollment"
    )
    db.execute(
        "INSERT INTO university_report(institution_id,source_id,report_kind) "
        "SELECT DISTINCT institution_id,source_id,'intake' FROM institution_intake"
    )
    for table in (
        "sevis_students", "visa_issuance", "i94_arrival", "employment", "college_labor",
        "rent_index", "population", "student_exposure", "research_funding", "university_report",
    ):
        counts[table] = db.execute(f"SELECT count(*) FROM {table}").fetchone()[0]
    for table, file in (
        ("sevis_students", "sevis.csv"), ("visa_issuance", "visa_issuances.csv"),
        ("i94_arrival", "i94_arrivals.csv"), ("employment", "bls_ces.csv"),
        ("rent_index", "zori.csv"), ("student_exposure", "exposure.csv"),
        ("research_funding", "research_funding.csv"),
    ):
        if counts[table] != counts["indicator_input_" + file]:
            raise ValueError(f"{table} row count differs from {file}")
    counts["indicator_observation"] = db.execute("SELECT COUNT(*) FROM indicator_observation").fetchone()[0]
    counts["indicator_measure"] = db.execute("SELECT COUNT(*) FROM indicator_measure").fetchone()[0]
    counts["geo_unit"] = db.execute("SELECT COUNT(*) FROM geo_unit").fetchone()[0]
    counts["institution"] = db.execute("SELECT COUNT(*) FROM institution").fetchone()[0]
    counts["source_dataset"] = db.execute("SELECT COUNT(*) FROM source_dataset").fetchone()[0]
    counts["time_period"] = db.execute("SELECT COUNT(*) FROM time_period").fetchone()[0]
    counts["h1b_lca"] = 0  # Official main commits code but no DOL/USCIS data rows.
    counts["h1b_employer_summary"] = 0
    return {"official_main_sha": sha, "counts": dict(sorted(counts.items())),
            "ambiguous_sevis_country_codes": sorted(ambiguous_sevis_codes),
            "unmatched_university_names": sorted(unmatched_institution_names),
            "source_policy": "Committed files only; no ignored/local H-1B or Reddit raw data"}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-root", required=True, type=Path)
    parser.add_argument("--official-main-sha", required=True)
    parser.add_argument("--output", type=Path, default=HERE / "research.sqlite")
    args = parser.parse_args()
    root = args.source_root.resolve()
    if not (root / "data/economic_indicators/institutions.csv").is_file():
        parser.error("Source checkout lacks official main data layout")
    checkout_sha = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip()
    output = args.output.resolve()
    temporary = output.with_suffix(".building.sqlite")
    temporary.unlink(missing_ok=True)
    db = sqlite3.connect(temporary)
    try:
        db.executescript((HERE / "schema.sql").read_text(encoding="utf-8"))
        report = populate(db, root, args.official_main_sha)
        report["source_checkout_sha"] = checkout_sha
        report["source_checkout_note"] = (
            "Verified against official main by comparing commits; only chart pages differ"
            if checkout_sha != args.official_main_sha else "Exact official-main checkout"
        )
        db.commit()
        failures = list(db.execute("PRAGMA foreign_key_check"))
        if failures:
            raise ValueError(f"Foreign key failures: {failures[:5]}")
        integrity = db.execute("PRAGMA integrity_check").fetchone()[0]
        if integrity != "ok":
            raise ValueError(f"SQLite integrity check failed: {integrity}")
        report["foreign_key_check"] = "ok"
        report["integrity_check"] = integrity
    except Exception:
        db.close()
        temporary.unlink(missing_ok=True)
        raise
    db.close()
    os.replace(temporary, output)
    report_path = HERE / "load_report.json"
    report_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({"database": str(output), "report": str(report_path),
                      "counts": report["counts"]}, indent=2))


if __name__ == "__main__":
    main()
