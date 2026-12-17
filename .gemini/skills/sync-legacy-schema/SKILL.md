---
name: sync-legacy-schema
description: Audits new legacy MainDatabase SQLite dumps placed in .dummy/, diffs changes against the previous snapshot and Flutter Drift tables, and updates documents/legacy-sync/ reports and feature tracker.
---

# Sync Legacy MainDatabase Schema

Use this skill whenever the user drops a new legacy **MainDatabase** `.sqlite` file into `.dummy/` or asks to check/sync legacy database changes against Flutter Drift (`lib/core/database/tables/main/`).

> **Scope Constraint:** Only audit **MainDatabase**. Do NOT audit or sync `SettingDatabase` or `MasterDatabase` (those are managed independently in this project). Legacy migration metadata tables (`SequelizeMeta`) are ignored automatically and must not be created in Flutter.

## Workflow

1. **Preview changes (read-only first):**
   ```bash
   python3 scripts/sync_legacy_schema.py --compare
   ```
   *(Pass `--file .dummy/<filename>.sqlite` if the user specified a particular file.)*

2. **Summarize findings clearly to the user:**
   - **Delta since previous snapshot**: newly added/removed tables, and added/removed/modified columns.
   - **Actionable gap vs Flutter Drift**: tables and columns missing from `lib/core/database/tables/main/`.

3. **Update snapshot & reports (when requested or after confirmation):**
   ```bash
   python3 scripts/sync_legacy_schema.py --update
   ```
   This updates:
   - `documents/legacy-sync/snapshots/main_schema.json` (only if schema changed)
   - `documents/legacy-sync/schema-changelog.md` (prepends a dated delta entry only if changed)
   - `documents/legacy-sync/schema-gap-report.md` (always refreshed against current Drift tables and `schema-ignore.json`)

4. **Update `documents/legacy-sync/feature-parity-tracker.md` & `schema-ignore.json`:**
   - For newly detected tables/columns, propose or add grouped feature rows in `feature-parity-tracker.md` (status `🔴 Todo`).
   - If the user decides to skip or rename a table/column in Flutter, add it with a clear `reason` in `documents/legacy-sync/schema-ignore.json` and re-run `--update` so `schema-gap-report.md` stays noise-free.
   - Do NOT modify Drift table files in `lib/core/database/tables/main/` unless the user explicitly asks to implement them.
