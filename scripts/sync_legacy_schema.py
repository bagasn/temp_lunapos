#!/usr/bin/env python3
"""Audit and track legacy MainDatabase SQLite schema changes against Drift.

Usage:
  python3 scripts/sync_legacy_schema.py --compare
  python3 scripts/sync_legacy_schema.py --update
  python3 scripts/sync_legacy_schema.py --file .dummy/dev_db_4731_5722.sqlite --update
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import re
import sqlite3
import sys
from typing import Any

ROOT_DIR = Path(__file__).resolve().parent.parent
DUMMY_DIR = ROOT_DIR / ".dummy"
DRIFT_MAIN_TABLES_DIR = ROOT_DIR / "lib" / "core" / "database" / "tables" / "main"
LEGACY_SYNC_DIR = ROOT_DIR / "documents" / "legacy-sync"
SNAPSHOTS_DIR = LEGACY_SYNC_DIR / "snapshots"
SNAPSHOT_FILE = SNAPSHOTS_DIR / "main_schema.json"
IGNORE_FILE = LEGACY_SYNC_DIR / "schema-ignore.json"
GAP_REPORT_FILE = LEGACY_SYNC_DIR / "schema-gap-report.md"
CHANGELOG_FILE = LEGACY_SYNC_DIR / "schema-changelog.md"

EXCLUDED_DB_KEYWORDS = ("setting", "master")
IGNORED_INTERNAL_TABLES = {"sequelizemeta"}
CHANGELOG_MARKER = "<!-- CHANGELOG_ENTRIES_START -->"


def norm(name: str) -> str:
    """Normalize identifier for case/underscore-insensitive matching."""
    return re.sub(r"_", "", name).lower()


def find_main_sqlite(explicit_file: str | None) -> Path | None:
    """Locate the target MainDatabase SQLite file in .dummy/."""
    if explicit_file:
        path = Path(explicit_file)
        if not path.is_absolute():
            path = ROOT_DIR / path
        if not path.is_file():
            sys.exit(f"ERROR: SQLite file not found: {path}")
        return path

    if not DUMMY_DIR.is_dir():
        return None

    candidates = [
        p
        for p in DUMMY_DIR.iterdir()
        if p.is_file()
        and p.suffix.lower() in (".sqlite", ".sqlite3", ".db")
        and not any(kw in p.name.lower() for kw in EXCLUDED_DB_KEYWORDS)
    ]
    if not candidates:
        return None

    candidates.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    if len(candidates) > 1:
        names = ", ".join(p.name for p in candidates)
        print(
            f"[info] Multiple MainDatabase candidates in .dummy/ ({names}); "
            f"using most recent: {candidates[0].name}"
        )
    return candidates[0]


def extract_sqlite_schema(db_path: Path) -> dict[str, Any]:
    """Extract schema metadata from a SQLite database in read-only mode."""
    uri = f"file:{db_path.resolve()}?mode=ro"
    con = sqlite3.connect(uri, uri=True)
    try:
        table_names = [
            row[0]
            for row in con.execute(
                "SELECT name FROM sqlite_master "
                "WHERE type='table' AND name NOT LIKE 'sqlite_%' "
                "ORDER BY name"
            )
        ]

        tables: dict[str, Any] = {}
        for tname in table_names:
            if tname.lower() in IGNORED_INTERNAL_TABLES:
                continue

            columns = []
            for cid, name, col_type, notnull, dflt_value, pk in con.execute(
                f'PRAGMA table_info("{tname}")'
            ):
                columns.append(
                    {
                        "name": name,
                        "type": (col_type or "").strip(),
                        "notnull": bool(notnull),
                        "default": dflt_value,
                        "pk": int(pk),
                    }
                )

            indexes = []
            for seq, idx_name, unique, origin, partial in con.execute(
                f'PRAGMA index_list("{tname}")'
            ):
                if idx_name.startswith("sqlite_autoindex_"):
                    continue
                idx_cols = [
                    r[2]
                    for r in con.execute(f'PRAGMA index_info("{idx_name}")')
                    if r[2] is not None
                ]
                indexes.append(
                    {
                        "name": idx_name,
                        "unique": bool(unique),
                        "columns": idx_cols,
                    }
                )
            indexes.sort(key=lambda idx: idx["name"])

            tables[tname] = {
                "columns": columns,
                "indexes": indexes,
            }

        return {
            "database": "main",
            "sourceFile": db_path.name,
            "capturedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "tableCount": len(tables),
            "tables": tables,
        }
    finally:
        con.close()


def parse_drift_main_tables() -> dict[str, dict[str, Any]]:
    """Parse Drift table definitions under lib/core/database/tables/main/."""
    tables: dict[str, dict[str, Any]] = {}
    if not DRIFT_MAIN_TABLES_DIR.is_dir():
        return tables

    table_name_re = re.compile(
        r"String\??\s+get\s+tableName\s*=>\s*['\"]([^'\"]+)['\"]"
    )
    col_re = re.compile(
        r"(?:Text|Int|Int64|Real|Bool|DateTime|Blob)Column\s+get\s+(\w+)\s*=>([^;]+);",
        re.MULTILINE,
    )
    named_re = re.compile(r"\.named\(\s*['\"]([^'\"]+)['\"]\s*\)")

    for dart_file in sorted(DRIFT_MAIN_TABLES_DIR.glob("*.dart")):
        content = dart_file.read_text(encoding="utf-8")
        # Strip single-line comments to avoid matching commented-out columns
        cleaned = re.sub(r"//.*", "", content)

        tmatch = table_name_re.search(cleaned)
        tname = tmatch.group(1) if tmatch else dart_file.stem

        cols: list[str] = []
        for match in col_re.finditer(cleaned):
            getter_name = match.group(1)
            expr = match.group(2)
            nmatch = named_re.search(expr)
            col_name = nmatch.group(1) if nmatch else getter_name
            cols.append(col_name)

        rel_path = dart_file.relative_to(ROOT_DIR).as_posix()
        tables[tname] = {
            "file": rel_path,
            "columns": cols,
        }

    return tables


def load_json_if_exists(path: Path, default: Any) -> Any:
    if not path.is_file():
        return default
    return json.loads(path.read_text(encoding="utf-8"))


def compute_snapshot_delta(
    prev: dict[str, Any] | None, curr: dict[str, Any]
) -> dict[str, Any]:
    """Compare current SQLite snapshot against previous snapshot."""
    if prev is None:
        return {
            "isBaseline": True,
            "hasChanges": True,
            "addedTables": sorted(curr.get("tables", {}).keys()),
            "removedTables": [],
            "modifiedTables": {},
        }

    prev_tables = prev.get("tables", {})
    curr_tables = curr.get("tables", {})

    added_tables = sorted(set(curr_tables) - set(prev_tables))
    removed_tables = sorted(set(prev_tables) - set(curr_tables))

    modified_tables: dict[str, dict[str, Any]] = {}
    for tname in sorted(set(prev_tables) & set(curr_tables)):
        p_cols = {c["name"]: c for c in prev_tables[tname].get("columns", [])}
        c_cols = {c["name"]: c for c in curr_tables[tname].get("columns", [])}

        added_cols = [c_cols[n] for n in sorted(set(c_cols) - set(p_cols))]
        removed_cols = [p_cols[n] for n in sorted(set(p_cols) - set(c_cols))]
        changed_cols = []
        for n in sorted(set(p_cols) & set(c_cols)):
            if p_cols[n] != c_cols[n]:
                changed_cols.append({"name": n, "before": p_cols[n], "after": c_cols[n]})

        if added_cols or removed_cols or changed_cols:
            modified_tables[tname] = {
                "addedColumns": added_cols,
                "removedColumns": removed_cols,
                "changedColumns": changed_cols,
            }

    has_changes = bool(
        added_tables
        or removed_tables
        or modified_tables
    )

    return {
        "isBaseline": False,
        "hasChanges": has_changes,
        "addedTables": added_tables,
        "removedTables": removed_tables,
        "modifiedTables": modified_tables,
    }


def compute_drift_gap(
    snapshot: dict[str, Any],
    drift_tables: dict[str, dict[str, Any]],
    ignore_cfg: dict[str, Any],
) -> dict[str, Any]:
    """Compare SQLite snapshot against Drift MainDatabase tables using ignore rules."""
    table_aliases: dict[str, str] = ignore_cfg.get("tableAliases", {})
    column_aliases: dict[str, dict[str, str]] = ignore_cfg.get("columnAliases", {})
    ignored_tables: dict[str, Any] = ignore_cfg.get("ignoredTables", {})
    ignored_columns: dict[str, dict[str, Any]] = ignore_cfg.get("ignoredColumns", {})

    sql_tables: dict[str, Any] = snapshot.get("tables", {})
    drift_by_norm = {norm(name): name for name in drift_tables}

    matched_drift_tables: set[str] = set()
    missing_tables: list[dict[str, Any]] = []
    skipped_tables: list[dict[str, Any]] = []
    aliased_tables_used: list[dict[str, str]] = []
    aliased_columns_used: list[dict[str, str]] = []
    skipped_columns_used: list[dict[str, str]] = []
    tables_with_missing_cols: list[dict[str, Any]] = []
    matched_count = 0

    for sql_tname in sorted(sql_tables.keys()):
        if sql_tname in ignored_tables:
            reason = (
                ignored_tables[sql_tname].get("reason", "")
                if isinstance(ignored_tables[sql_tname], dict)
                else str(ignored_tables[sql_tname])
            )
            skipped_tables.append({"table": sql_tname, "reason": reason})
            continue

        drift_tname: str | None = None
        if sql_tname in table_aliases:
            target = table_aliases[sql_tname]
            if target in drift_tables:
                drift_tname = target
                aliased_tables_used.append({"sqlite": sql_tname, "drift": drift_tname})
        elif norm(sql_tname) in drift_by_norm:
            drift_tname = drift_by_norm[norm(sql_tname)]

        if drift_tname is None:
            missing_tables.append(
                {
                    "table": sql_tname,
                    "columns": sql_tables[sql_tname].get("columns", []),
                }
            )
            continue

        matched_count += 1
        matched_drift_tables.add(drift_tname)

        drift_cols = drift_tables[drift_tname]["columns"]
        drift_col_norms = {norm(c): c for c in drift_cols}
        t_col_aliases = column_aliases.get(sql_tname, {})
        t_ignored_cols = ignored_columns.get(sql_tname, {})

        missing_cols = []
        for col in sql_tables[sql_tname].get("columns", []):
            cname = col["name"]
            if cname in t_ignored_cols:
                reason = (
                    t_ignored_cols[cname].get("reason", "")
                    if isinstance(t_ignored_cols[cname], dict)
                    else str(t_ignored_cols[cname])
                )
                skipped_columns_used.append(
                    {"table": sql_tname, "column": cname, "reason": reason}
                )
                continue

            if cname in t_col_aliases:
                target_col = t_col_aliases[cname]
                if norm(target_col) in drift_col_norms:
                    aliased_columns_used.append(
                        {
                            "table": sql_tname,
                            "sqlite": cname,
                            "drift": drift_col_norms[norm(target_col)],
                        }
                    )
                    continue

            if norm(cname) not in drift_col_norms:
                missing_cols.append(col)

        if missing_cols:
            tables_with_missing_cols.append(
                {
                    "sqliteTable": sql_tname,
                    "driftTable": drift_tname,
                    "driftFile": drift_tables[drift_tname]["file"],
                    "missingColumns": missing_cols,
                }
            )

    drift_only_tables = [
        {"table": t, "file": drift_tables[t]["file"]}
        for t in sorted(set(drift_tables.keys()) - matched_drift_tables)
    ]

    return {
        "sqliteTableCount": len(sql_tables),
        "driftTableCount": len(drift_tables),
        "matchedTableCount": matched_count,
        "missingTables": missing_tables,
        "tablesWithMissingColumns": tables_with_missing_cols,
        "driftOnlyTables": drift_only_tables,
        "skippedTables": skipped_tables,
        "skippedColumns": skipped_columns_used,
        "aliasedTables": aliased_tables_used,
        "aliasedColumns": aliased_columns_used,
    }


def format_col_spec(col: dict[str, Any]) -> str:
    parts = [col.get("type") or "ANY"]
    if col.get("pk"):
        parts.append("PK")
    if col.get("notnull"):
        parts.append("NOT NULL")
    if col.get("default") is not None:
        parts.append(f"DEFAULT {col['default']}")
    return ", ".join(parts)


def render_gap_report(snapshot: dict[str, Any], gap: dict[str, Any]) -> str:
    """Render documents/legacy-sync/schema-gap-report.md."""
    total_missing_cols = sum(
        len(item["missingColumns"]) for item in gap["tablesWithMissingColumns"]
    )
    lines: list[str] = [
        "# MainDatabase Schema Gap Report (Legacy SQLite vs Flutter Drift)",
        "",
        "> File ini di-generate otomatis oleh `python3 scripts/sync_legacy_schema.py --update`.",
        "> Jangan edit manual — untuk menyaring item yang sengaja di-skip atau berbeda nama, edit [`schema-ignore.json`](./schema-ignore.json) lalu jalankan `--update` ulang.",
        "",
        "## Ringkasan",
        "",
        "| Metrik | Nilai |",
        "|---|---|",
        f"| Sumber Snapshot | `{snapshot.get('sourceFile', '-')}` |",
        f"| Snapshot Diambil | `{snapshot.get('capturedAt', '-')}` |",
        f"| Total Tabel di Legacy SQLite | {gap['sqliteTableCount']} |",
        f"| Total Tabel di Drift (`lib/core/database/tables/main/`) | {gap['driftTableCount']} |",
        f"| Tabel Cocok (Matched / Aliased) | {gap['matchedTableCount']} |",
        f"| **Tabel Baru Belum Ada di Drift** | **{len(gap['missingTables'])}** |",
        f"| **Tabel Existing dengan Kolom Kurang di Drift** | **{len(gap['tablesWithMissingColumns'])}** ({total_missing_cols} kolom) |",
        f"| Tabel Khusus Drift (Tidak Ada di SQLite) | {len(gap['driftOnlyTables'])} |",
        f"| Item Di-ignore (`schema-ignore.json`) | {len(gap['skippedTables'])} tabel, {len(gap['skippedColumns'])} kolom |",
        "",
        "---",
        "",
        f"## 1. Tabel Baru Belum Ada di Drift ({len(gap['missingTables'])})",
        "",
    ]

    if not gap["missingTables"]:
        lines.append("_Tidak ada tabel baru yang belum diterapkan di Drift._")
        lines.append("")
    else:
        for item in gap["missingTables"]:
            tname = item["table"]
            cols = item["columns"]
            lines.append(f"### `{tname}` ({len(cols)} kolom)")
            lines.append("")
            lines.append("| Kolom | Spesifikasi SQLite |")
            lines.append("|---|---|")
            for col in cols:
                lines.append(f"| `{col['name']}` | `{format_col_spec(col)}` |")
            lines.append("")

    lines.extend(
        [
            "---",
            "",
            f"## 2. Kolom Belum Ada di Tabel Drift Existing ({len(gap['tablesWithMissingColumns'])} tabel, {total_missing_cols} kolom)",
            "",
        ]
    )

    if not gap["tablesWithMissingColumns"]:
        lines.append("_Semua tabel yang cocok sudah memiliki kolom lengkap._")
        lines.append("")
    else:
        for item in gap["tablesWithMissingColumns"]:
            lines.append(
                f"### `{item['sqliteTable']}` → `{item['driftFile']}` ({len(item['missingColumns'])} kolom)"
            )
            lines.append("")
            lines.append("| Kolom | Spesifikasi SQLite |")
            lines.append("|---|---|")
            for col in item["missingColumns"]:
                lines.append(f"| `{col['name']}` | `{format_col_spec(col)}` |")
            lines.append("")

    if gap["driftOnlyTables"]:
        lines.extend(
            [
                "---",
                "",
                f"## 3. Tabel Hanya Ada di Drift ({len(gap['driftOnlyTables'])})",
                "",
                "| Tabel Drift | File |",
                "|---|---|",
            ]
        )
        for item in gap["driftOnlyTables"]:
            lines.append(f"| `{item['table']}` | `{item['file']}` |")
        lines.append("")

    lines.extend(
        [
            "---",
            "",
            "## Konfigurasi Aktif dari `schema-ignore.json`",
            "",
        ]
    )

    if gap["aliasedTables"]:
        lines.append("### Table Aliases")
        lines.append("")
        lines.append("| SQLite | Drift |")
        lines.append("|---|---|")
        for a in gap["aliasedTables"]:
            lines.append(f"| `{a['sqlite']}` | `{a['drift']}` |")
        lines.append("")

    if gap["aliasedColumns"]:
        lines.append("### Column Aliases")
        lines.append("")
        lines.append("| Tabel | Kolom SQLite | Kolom Drift |")
        lines.append("|---|---|---|")
        for a in gap["aliasedColumns"]:
            lines.append(f"| `{a['table']}` | `{a['sqlite']}` | `{a['drift']}` |")
        lines.append("")

    if gap["skippedTables"]:
        lines.append("### Ignored Tables")
        lines.append("")
        lines.append("| Tabel | Alasan |")
        lines.append("|---|---|")
        for s in gap["skippedTables"]:
            lines.append(f"| `{s['table']}` | {s['reason'] or '-'} |")
        lines.append("")

    if gap["skippedColumns"]:
        lines.append("### Ignored Columns")
        lines.append("")
        lines.append("| Tabel | Kolom | Alasan |")
        lines.append("|---|---|---|")
        for s in gap["skippedColumns"]:
            lines.append(
                f"| `{s['table']}` | `{s['column']}` | {s['reason'] or '-'} |"
            )
        lines.append("")

    if not (
        gap["aliasedTables"]
        or gap["aliasedColumns"]
        or gap["skippedTables"]
        or gap["skippedColumns"]
    ):
        lines.append("_Belum ada alias atau ignore yang aktif._")
        lines.append("")

    return "\n".join(lines)


def render_changelog_entry(snapshot: dict[str, Any], delta: dict[str, Any]) -> str:
    """Render a single dated entry for schema-changelog.md."""
    date_str = datetime.now().strftime("%Y-%m-%d")
    source_file = snapshot.get("sourceFile", "-")
    table_count = snapshot.get("tableCount", 0)

    if delta["isBaseline"]:
        lines = [
            f"## [{date_str}] Baseline Snapshot — `{source_file}`",
            "",
            f"- **Total Tabel**: {table_count}",
            "",
        ]
        return "\n".join(lines)

    lines = [
        f"## [{date_str}] Update Snapshot — `{source_file}`",
        "",
        f"- **Total Tabel**: {table_count}",
    ]

    if delta["addedTables"]:
        lines.append(f"- **Tabel Baru ({len(delta['addedTables'])})**:")
        for t in delta["addedTables"]:
            cols = [c["name"] for c in snapshot["tables"][t]["columns"]]
            lines.append(f"  - `{t}` ({len(cols)} kolom: {', '.join(f'`{c}`' for c in cols)})")

    if delta["removedTables"]:
        lines.append(f"- **Tabel Dihapus ({len(delta['removedTables'])})**:")
        for t in delta["removedTables"]:
            lines.append(f"  - `{t}`")

    if delta["modifiedTables"]:
        lines.append(
            f"- **Perubahan Kolom pada Tabel Existing ({len(delta['modifiedTables'])} tabel)**:"
        )
        for t, changes in delta["modifiedTables"].items():
            lines.append(f"  - **`{t}`**:")
            for c in changes["addedColumns"]:
                lines.append(f"    - `+ {c['name']}` (`{format_col_spec(c)}`)")
            for c in changes["removedColumns"]:
                lines.append(f"    - `- {c['name']}` (`{format_col_spec(c)}`)")
            for c in changes["changedColumns"]:
                lines.append(
                    f"    - `~ {c['name']}`: `{format_col_spec(c['before'])}` → `{format_col_spec(c['after'])}`"
                )

    lines.append("")
    return "\n".join(lines)


def update_changelog(snapshot: dict[str, Any], delta: dict[str, Any]) -> None:
    """Prepend a new entry to schema-changelog.md."""
    entry = render_changelog_entry(snapshot, delta)
    header = (
        "# MainDatabase Legacy Schema Changelog\n\n"
        "Log kronologis perubahan skema **MainDatabase** dari project awal (React Native) "
        "setiap kali dump `.sqlite` baru dimasukkan ke `.dummy/` dan di-sync.\n\n"
        f"{CHANGELOG_MARKER}\n\n"
    )

    if not CHANGELOG_FILE.is_file():
        CHANGELOG_FILE.write_text(header + entry, encoding="utf-8")
        return

    existing = CHANGELOG_FILE.read_text(encoding="utf-8")
    if CHANGELOG_MARKER in existing:
        before, after = existing.split(CHANGELOG_MARKER, 1)
        updated = before + CHANGELOG_MARKER + "\n\n" + entry + after.lstrip("\n")
    else:
        updated = header + entry + "\n" + existing

    CHANGELOG_FILE.write_text(updated, encoding="utf-8")


def print_summary(
    snapshot: dict[str, Any],
    delta: dict[str, Any],
    gap: dict[str, Any],
    used_cached_snapshot: bool,
) -> None:
    """Print concise terminal summary."""
    print("=== MainDatabase Legacy Schema Audit ===")
    src_note = " (cached snapshot)" if used_cached_snapshot else ""
    print(f"Source           : {snapshot.get('sourceFile')}{src_note}")
    print(
        f"Tables           : SQLite={gap['sqliteTableCount']} | "
        f"Drift={gap['driftTableCount']} | Matched={gap['matchedTableCount']}"
    )
    print("")

    print("--- 1. Delta vs Previous Snapshot ---")
    if delta["isBaseline"]:
        print(f"  [baseline] No previous snapshot. {len(delta['addedTables'])} tables recorded.")
    elif not delta["hasChanges"]:
        print("  No schema changes since last snapshot.")
    else:
        print(f"  Added tables    : {len(delta['addedTables'])} {delta['addedTables']}")
        print(f"  Removed tables  : {len(delta['removedTables'])} {delta['removedTables']}")
        print(f"  Modified tables : {len(delta['modifiedTables'])}")
        for t, ch in delta["modifiedTables"].items():
            added = [c["name"] for c in ch["addedColumns"]]
            removed = [c["name"] for c in ch["removedColumns"]]
            changed = [c["name"] for c in ch["changedColumns"]]
            print(f"    * {t}: +{added} -{removed} ~{changed}")
    print("")

    total_missing_cols = sum(
        len(item["missingColumns"]) for item in gap["tablesWithMissingColumns"]
    )
    print("--- 2. Actionable Gap vs Flutter Drift ---")
    print(f"  Missing tables in Drift  : {len(gap['missingTables'])}")
    if gap["missingTables"]:
        print(
            "    "
            + ", ".join(item["table"] for item in gap["missingTables"])
        )
    print(
        f"  Tables w/ missing cols   : {len(gap['tablesWithMissingColumns'])} "
        f"({total_missing_cols} columns)"
    )
    for item in gap["tablesWithMissingColumns"]:
        cols = [c["name"] for c in item["missingColumns"]]
        print(f"    * {item['sqliteTable']}: {cols}")
    if gap["driftOnlyTables"]:
        print(
            f"  Drift-only tables        : "
            f"{[t['table'] for t in gap['driftOnlyTables']]}"
        )
    print(
        f"  Active ignore/aliases    : "
        f"{len(gap['aliasedTables'])} table alias, {len(gap['aliasedColumns'])} col alias, "
        f"{len(gap['skippedTables'])} ignored tables, {len(gap['skippedColumns'])} ignored cols"
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Audit legacy MainDatabase SQLite schema vs Flutter Drift tables."
    )
    parser.add_argument(
        "--file",
        help="Path to MainDatabase .sqlite file (defaults to newest Main DB in .dummy/).",
    )
    mode_group = parser.add_mutually_exclusive_group()
    mode_group.add_argument(
        "--compare",
        action="store_true",
        help="Read-only preview (default).",
    )
    mode_group.add_argument(
        "--update",
        action="store_true",
        help="Update snapshot JSON, append changelog if changed, and regenerate gap report.",
    )
    args = parser.parse_args()

    prev_snapshot = load_json_if_exists(SNAPSHOT_FILE, None)
    db_path = find_main_sqlite(args.file)

    used_cached_snapshot = False
    if db_path is not None:
        curr_snapshot = extract_sqlite_schema(db_path)
    elif prev_snapshot is not None:
        print(
            "[info] No MainDatabase .sqlite found in .dummy/; "
            "using existing snapshot at documents/legacy-sync/snapshots/main_schema.json."
        )
        curr_snapshot = prev_snapshot
        used_cached_snapshot = True
    else:
        sys.exit(
            "ERROR: No MainDatabase .sqlite found in .dummy/ and no existing snapshot found."
        )

    ignore_cfg = load_json_if_exists(
        IGNORE_FILE,
        {
            "tableAliases": {},
            "columnAliases": {},
            "ignoredTables": {},
            "ignoredColumns": {},
        },
    )
    drift_tables = parse_drift_main_tables()
    delta = compute_snapshot_delta(prev_snapshot, curr_snapshot)

    # Keep previous snapshot metadata when schema didn't change
    effective_snapshot = (
        prev_snapshot
        if (prev_snapshot is not None and not delta["hasChanges"])
        else curr_snapshot
    )
    gap = compute_drift_gap(effective_snapshot, drift_tables, ignore_cfg)

    print_summary(effective_snapshot, delta, gap, used_cached_snapshot)

    if args.update:
        SNAPSHOTS_DIR.mkdir(parents=True, exist_ok=True)
        if delta["hasChanges"]:
            SNAPSHOT_FILE.write_text(
                json.dumps(curr_snapshot, indent=2, ensure_ascii=False) + "\n",
                encoding="utf-8",
            )
            update_changelog(curr_snapshot, delta)
            print(f"\n[updated] {SNAPSHOT_FILE.relative_to(ROOT_DIR)}")
            print(f"[updated] {CHANGELOG_FILE.relative_to(ROOT_DIR)}")
        else:
            print(
                "\n[unchanged] Snapshot & changelog skipped (no schema delta)."
            )

        GAP_REPORT_FILE.write_text(
            render_gap_report(effective_snapshot, gap), encoding="utf-8"
        )
        print(f"[updated] {GAP_REPORT_FILE.relative_to(ROOT_DIR)}")


if __name__ == "__main__":
    main()
