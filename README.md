# Project module family

This directory contains multiple independently evolving project-related packages and a legacy construction application. It is not one installable package and must not be treated as one monolithic plugin.

## Package inventory

| Path | Intended responsibility | Composition |
|---|---|---|
| `ky_project_core/` | Framework-neutral project identifiers and shared value contracts | Shared by project feature packages |
| `ky_project_management/` | Project portfolio, lifecycle, governance and custom attributes | Optional host-composed capability |
| `ky_project_schedule/` | Generic Project schedule domain: immutable schedule/task values, progress/status, assignee references, hierarchy and multi-edge dependency invariants | Optional pure-Dart capability; M40 domain foundation only, no commands or persistence yet |
| `ky_project_sqlite/` | Optional SQLite adapter over the shared `alhambra_data.Database` contract | Host-selected; never required by remote/API hosts |
| `ky_project/` | Transitional project feature facade and legacy UI | Compatibility/feature facade; inspect public API before use |
| `ky_gantt/` | Schedule timeline and planning interactions | Optional; requires host schedule ports |
| `ky_scrumboard/` | Board and sprint workflow | Optional; board-specific semantics |
| `ky_dashboard_project/` | Project analytics presentation | Optional; requires host analytics provider and optional Tenun chart catalog |
| `ky_proposal/` | Proposal/intake workflow | Optional adjacent capability |
| `ky_meeting/` | Meeting and collaboration | Optional adjacent capability |
| `construction/` | Construction vertical application, BOQ and quantity workflows | Downstream vertical composition, not generic Project Core |

This inventory describes intended ownership from the source audit; it does not assert that every package is independently buildable, plugin-ready or released. `ky_project_schedule/` is a reserved future package boundary, not a directory or implemented package in the current tree.

## Documentation

- [Project package boundary audit M37](docs/PROJECT_PACKAGE_BOUNDARY_AUDIT_M37.md)
- [Project Core pure-Dart boundary M38](docs/PROJECT_CORE_PURE_DART_M38.md)
- [Project calendar date value M39](docs/PROJECT_CALENDAR_DATE_M39.md)
- [Project Schedule domain foundation M40](docs/PROJECT_SCHEDULE_DOMAIN_FOUNDATION_M40.md)

## Dependency and migration rules

- Keep Project Core free of Flutter UI, persistence, identity profiles, authorization, finance ledger and plugin lifecycle.
- Keep Finance optional. Project budget/planning projections are not accounting postings.
- Do not merge Project tasks, Gantt schedule tasks and Scrumboard work items by name alone.
- Do not make Dashboard the analytics source of truth; query and authorization belong to the host analytics capability.
- Do not move Construction BOQ/quantity semantics into generic Project.
- Trace imports, public exports, route/provider consumers and persisted formats before moving or deleting legacy code.
- Prefer explicit adapters and deprecation windows over breaking public APIs or silently rewriting persisted data.

Run package checks from each package's own directory in the resolved Flutter workspace. See [repository module catalog](README.md) and [repository-wide guidance](AGENTS.md).


## Schedule capability ownership (M32)

The generic Project Schedule domain is a separate optional capability reserved as `ky_project_schedule`; Project Management remains portfolio/lifecycle/governance, Construction retains vertical-specific schedule semantics, and Gantt remains a host-adapted visualization/intent consumer. Do not add task persistence to portfolio snapshots or make Gantt depend on either domain implementation. See [M32 ownership decision](docs/PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md).


## Generic Project Schedule design M33

- [M33 domain design](docs/PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md)
- [M32 ownership decision](docs/PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md)
- [Schedule capability documentation](docs/capabilities/project-scheduREADME.md)

The reserved `ky_project_schedule/` boundary remains unimplemented. M33 defines the aggregate, date/status/progress semantics, dependency graph, commands, read projections, Gantt compatibility gap and legacy migration gates. Do not create storage or migrate legacy state in this milestone.
