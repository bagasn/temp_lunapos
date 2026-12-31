---
name: update-sync-docs
description: Audits code changes in lib/core/sync/, lib/core/image_storage/, lib/shared/widgets/widgets/product_image.dart, and sync lifecycle callers, then updates documents/sync/ so documentation always reflects actual implementation facts.
---

# Update Sync Flow Documentation (`documents/sync/`)

Use this skill whenever any part of the Flutter Sync subsystem, Product Image Storage, or its lifecycle/UI callers changes (e.g., new endpoints, modified guards, changed timer intervals, new pull/push entities, changed image storage behavior, or new UI sync triggers).

> **Golden Rule:** Document **only verified implementation facts** from the current source code. Never carry over outdated assumptions or legacy middleware behavior that does not exist in Flutter.

---

## 1. Source Code → Documentation Mapping

Before editing any document, inspect the changed files and locate every impacted doc using this table:

| Changed Source Files | Impacted Docs in `documents/sync/` |
| --- | --- |
| Directory layout, DI (`sync_module.dart`, `product_image_storage_module.dart`), `api_endpoints.dart`, `dio_clients.dart` | `README.md`, `04-api-contracts-and-payloads.md` |
| `lib/core/sync/services/sync_service.dart`, `auto_sync_service.dart`, `network_checker*.dart`, `domain/entities/sync_*.dart` | `01-lifecycle-and-auto-sync.md`, `README.md` |
| Lifecycle callers (`boot_page.dart`, `auth_outlet_bloc.dart`, `login_pos_repository.dart`, `setting_system_bloc.dart`) | `01-lifecycle-and-auto-sync.md`, `03-push-and-manual-sync.md`, `README.md` |
| `lib/core/sync/data/handlers/sync_pull_handler.dart`, `lib/core/image_storage/**`, `lib/shared/widgets/widgets/product_image.dart` | `02-pull-and-image-storage.md`, `README.md` |
| `lib/core/sync/data/handlers/sync_push*.dart`, `setting_system_bloc.dart`, `system_section.dart` | `03-push-and-manual-sync.md`, `04-api-contracts-and-payloads.md` |
| `lib/core/sync/data/datasources/*.dart`, `lib/core/sync/data/models/**` | `04-api-contracts-and-payloads.md`, `02-pull-and-image-storage.md`, `03-push-and-manual-sync.md` |

---

## 2. Workflow

1. **Identify what changed:**
   - Run `git status` and `git diff --stat` (or inspect the files modified in the current task) across:
     - `lib/core/sync/`
     - `lib/core/image_storage/`
     - `lib/shared/widgets/widgets/product_image.dart`
     - `lib/core/network/api_endpoints.dart` & `dio_clients.dart`
     - Callers (`boot_page.dart`, `auth_outlet_bloc.dart`, `login_pos_repository.dart`, `setting_system_bloc.dart`, `system_section.dart`, or any new caller triggering sync).

2. **Verify factual accuracy against source code:**
   - **Guards & Lock (`01`)**: Verify exact guard execution order in `SyncService._runSync()` and behavior for `auto` vs `manual` lock collisions.
   - **Scheduler (`01`)**: Verify `defaultNormalInterval`, `defaultRetryInterval`, `defaultMaxFastRetryCount`, and recursive `Timer` scheduling in `AutoSyncService`.
   - **Pull & Image Storage (`02`)**: Verify `force == false` vs `force == true` endpoints, `lastSyncTime == null` fallback, soft-delete vs hard-delete vs upsert entity lists, SHA-256 key hashing, Native/Web storage implementations, and concurrency limit.
   - **Push & Manual Triggers (`03`)**: Verify sequential entity push order, query filters/limits, validation rules, error isolation, and UI triggers (including `GlobalLoaderOverlay` & l10n keys).
   - **API Contracts (`04`)**: Verify exact Retrofit HTTP methods, paths, `Dio` client (`authDio` / `lunaoneDio` / `basicDio`), and JSON payload/response field names.

3. **Update impacted Markdown files & Mermaid diagrams:**
   - Keep Mermaid diagrams syntactically valid (`flowchart TD`/`LR`, `sequenceDiagram`; quote labels containing special characters if needed).
   - Keep navigation header links intact across all 5 files (`README.md`, `01`–`04`).
   - If a new file is added to `documents/sync/`, update the index table in `documents/sync/README.md` (and `documents/README.md` if needed).

4. **Summarize documentation updates clearly to the user:**
   - List each updated document and the exact behavioral/contract changes recorded.
