# Project module family

This directory contains independently evolving project-related packages and a
legacy construction application. It is not one installable package and must
not be treated as one monolithic plugin.

## Package inventory

| Path | Intended responsibility | Composition |
|---|---|---|
| `ky_project_core/` | Framework-neutral project identifiers and shared value contracts | Shared by project feature packages |
| `ky_project_management/` | Project portfolio, lifecycle, governance and custom attributes | Optional host-composed capability |
| `ky_project_schedule/` | Generic schedule domain, task/dependency invariants, read and command contracts | Optional pure-Dart capability |
| `ky_project_sqlite/` | Optional SQLite adapter over the shared `alhambra_data.Database` contract | Host-selected; never required by remote/API hosts |
| `ky_project/` | Transitional project feature facade and legacy UI | Compatibility/feature facade; inspect public API before use |
| `ky_gantt/` | Schedule timeline and planning interactions | Optional; consumes host-adapted schedule read/write contracts |
| `ky_scrumboard/` | Board and sprint workflow | Board-specific semantics |
| `ky_dashboard_project/` | Project analytics presentation | Optional; requires host analytics provider and optional Tenun chart catalog |
| `ky_proposal/` | Proposal/intake workflow | Optional adjacent capability |
| `ky_meeting/` | Meeting and collaboration | Optional adjacent capability |
| `construction/` | Construction vertical application, BOQ and quantity workflows | Downstream vertical composition, not generic Project Core |

This inventory describes intended ownership from the source audit; it does not
assert that every package is independently buildable, plugin-ready or released.

## Documentation

- [Project package boundary audit M37](docs/PROJECT_PACKAGE_BOUNDARY_AUDIT_M37.md)
- [Project Core pure-Dart boundary M38](docs/PROJECT_CORE_PURE_DART_M38.md)
- [Project calendar date value M39](docs/PROJECT_CALENDAR_DATE_M39.md)
- [Project Schedule domain foundation M40](docs/PROJECT_SCHEDULE_DOMAIN_FOUNDATION_M40.md)
- [Project Schedule read contracts M41](docs/PROJECT_SCHEDULE_READ_CONTRACTS_M41.md)
- [Project Schedule command contracts M42](docs/PROJECT_SCHEDULE_COMMAND_CONTRACTS_M42.md)
- [Project Schedule canonical command representation M43](docs/PROJECT_SCHEDULE_COMMAND_CANONICALIZATION_M43.md)
- [Project Schedule execution context and transaction boundary M44](docs/PROJECT_SCHEDULE_COMMAND_EXECUTION_M44.md)
- [Project Schedule reference executor and contract tests M45](docs/PROJECT_SCHEDULE_COMMAND_EXECUTION_M45.md)
- [Project Schedule host authorization and side-effect contracts M46](docs/PROJECT_SCHEDULE_HOST_BOUNDARY_CONTRACTS_M46.md)

## Dependency and migration rules

- Keep Project Core free of Flutter UI, persistence, identity profiles, authorization, finance ledger and plugin lifecycle.
- Keep Finance optional. Project budget/planning projections are not accounting postings.
- Do not merge Project tasks, Gantt schedule tasks and Scrumboard work items by name alone.
- Do not make Dashboard the analytics source of truth; query and authorization belong to the host analytics capability.
- Do not move Construction BOQ/quantity semantics into generic Project.
- Trace imports, public exports, route/provider consumers and persisted formats before moving or deleting legacy code.
- Prefer explicit adapters and deprecation windows over breaking public APIs or silently rewriting persisted data.

## Schedule capability ownership

The generic Project Schedule domain is a separate optional capability in
`ky_project_schedule`; Project Management remains portfolio/lifecycle/governance,
Construction retains vertical-specific schedule semantics, and Gantt remains a
host-adapted visualization/intent consumer. See
[the M32 ownership decision](docs/PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md)
and [the M33 domain design](docs/PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md).

M40 implements the pure-Dart domain foundation, M41 adds read projections and
storage-neutral read contracts, M42 adds typed mutation contracts, M43 adds
versioned canonical command representation, M44 defines the authenticated
execution context and atomic host transaction protocol, M45 adds a test-only
reference executor, and M46 adds reference tests for re-authorization and
atomic audit/outbox intent. These milestones do not add production persistence,
concrete host authorization, durable transactional guarantees or legacy
migration.
