# Project package boundary and dependency audit (M37)

## Status

This is an evidence-based recovery audit, not a package migration or release-readiness claim. The source snapshot is pinned to Alhambra commit `663fe7b9af984cab5e0e21b1a44774dba757eadc`.

## Source integrity

- Historical source subtree: 872 Git tree entries (795 blobs and 77 trees).
- Destination comparison: all 872 historical paths are present.
- All 795 historical files are present.
- The only historical blob whose Git SHA differs is the root `README.md`, intentionally adjusted for the new repository location.
- No historical source path is missing.
- The corrected CI inventory gate is tracked separately by M36; its rerun must pass before M36 is considered complete.

## Package inventory

| Package | Declared role / observed boundary | Local dependency observations |
|---|---|---|
| `ky_project_core` | Shared Project identifiers and value types | Declares a Flutter SDK dependency despite the intended framework-neutral domain boundary. |
| `ky_project_management` | Project portfolio, lifecycle and governance | Depends on `ky_project_core` through a valid sibling path. |
| `ky_project` | Legacy Project feature and compatibility facade | Depends on `ky_project_core`; declares `fl_chart` and `intl`. Chart usage and consumer impact require source-level tracing before replacement/removal. |
| `ky_project_sqlite` | Optional SQLite portfolio read adapter | Depends on sibling `ky_project_management` and host-owned `alhambra_data` / `alhambra_data_sqlite` packages outside this repository. |
| `ky_gantt` | Gantt timeline visualization and planning interaction | Flutter/Riverpod UI package; keep schedule persistence and authorization in injected host ports. |
| `ky_scrumboard` | Board and sprint interaction | Separate board capability; do not treat its columns or sprint state as the canonical Project Schedule aggregate. |
| `ky_dashboard_project` | Optional Project dashboard presentation | Depends on host Alhambra UI and the Tenun chart adapter outside this repository. |
| `ky_meeting` | Meeting lifecycle capability | No local path dependency declared. |
| `ky_proposal` | Proposal lifecycle capability | No local path dependency declared. |

## Dependency findings

The restored package family declares seven local path dependency edges:

- Valid within this repository: `ky_project -> ky_project_core`, `ky_project_management -> ky_project_core`, `ky_project_sqlite -> ky_project_management`.
- Unresolved in this repository checkout: `ky_dashboard_project -> alhambra_charts_tenun`, `ky_dashboard_project -> alhambra_ui`, `ky_project_sqlite -> alhambra_data`, and `ky_project_sqlite -> alhambra_data_sqlite`.

The four unresolved paths point to packages owned by the Alhambra host repository. Do not add duplicate copies of those packages here, and do not guess Git URLs, tags or package versions. Decide the supported integration model explicitly:

1. Keep host-coupled adapters in the Alhambra monorepo, with this repository owning only portable Project capabilities; or
2. Publish/version the host contracts and adapters, then replace monorepo-relative paths with verified package constraints; or
3. Maintain a documented multi-repository workspace checkout that materializes the required sibling repositories at deterministic refs.

Until that decision is made, the two host-coupled packages are not independently resolvable from this repository alone. This is a workspace boundary issue, not evidence that the historical source files are missing.

## Architecture and consolidation gates

1. **Core purity:** inspect every import and public export in `ky_project_core`; remove Flutter dependencies only after confirming no Flutter API is part of its public contract. Keep IDs/references neutral and opaque.
2. **Schedule ownership:** create no generic task store in Project Management or Gantt. The reserved `ky_project_schedule` remains a distinct optional capability following M32/M33 decisions. Construction schedule semantics remain Construction-owned.
3. **Gantt compatibility:** current Gantt task presentation cannot safely flatten multiple schedule dependency edges into a single predecessor. Require a multi-edge, non-lossy adapter contract before enabling schedule writes.
4. **Dashboard charts:** `ky_dashboard_project` already declares `alhambra_charts_tenun`; preserve Tenun as the chart foundation. Do not add another chart library or migrate chart usage based only on a manifest declaration.
5. **Legacy chart dependency:** `ky_project` declares `fl_chart`. Trace all imports, exports, tests and downstream consumers before deciding whether this is legacy-only, replaceable by Tenun, or still required for compatibility.
6. **Persistence:** keep SQLite optional. Its host database lifecycle, encryption, backup, migration and transaction boundary remain host-owned.
7. **Capability independence:** Meeting, Proposal, Dashboard, Scrumboard, Gantt and Project Management must remain independently selectable where their contracts permit; do not introduce cross-capability runtime dependencies merely to simplify the workspace.
8. **Version compatibility:** declared Dart SDK constraints currently range from `^3.7.2` through `^3.13.2`, while Gantt declares Flutter `>=3.41.0`. Do not normalize these constraints until the supported toolchain and package-level analyzer/test matrix is verified.
9. **Public API audit:** before changing exports, inspect each package's public barrel, tests, serialization and all consumers. Preserve persisted keys, enum names and public compatibility with adapters/deprecation windows.

## Required validation before package changes

- Re-run the corrected M36 source inventory gate and retain its successful workflow evidence.
- Generate a complete import/export and package-consumer graph from the checked-out workspace.
- Verify every package's README, public barrel, test inventory and dependency direction.
- Run `dart pub get`, formatter, analyzer and tests in dependency order in the actual supported workspace. A standalone repository checkout cannot currently resolve the four host-owned path dependencies.
- Keep package changes small and ownership-driven; do not implement a package split, dependency replacement or public API removal from manifest inspection alone.

## Next implementation sequence

1. Resolve the workspace/package publication strategy for the four host-owned dependencies.
2. Make `ky_project_core` framework-neutral if its source and consumer audit confirms that boundary.
3. Audit `ky_project` legacy facade and chart imports before any deprecation.
4. Validate Gantt and Scrumboard public contracts independently of schedule persistence.
5. Only then implement the pure-Dart `ky_project_schedule` foundation against the M33 domain design and verified consumers.
