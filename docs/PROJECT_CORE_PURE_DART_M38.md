# M38 — Make Project Core framework-neutral

## Decision

`ky_project_core` is a pure-Dart contract package. It must not depend on Flutter, Flutter widgets, Flutter runtime services, persistence, networking, identity profiles, authorization or plugin lifecycle.

This is a package-boundary correction, not a change to the Project domain model.

## Changes

- Remove the Flutter SDK dependency and Flutter package metadata from `pubspec.yaml`.
- Replace the Flutter test harness with the standalone Dart `test` package.
- Use the Dart `lints` package for analysis rules.
- Add an isolated GitHub Actions workflow that runs `dart pub get`, formatting, analysis and tests from `ky_project_core/`.
- Keep the existing public barrel and domain types unchanged.

## Compatibility

The package version is advanced to `0.1.0` because this is the first explicit pure-Dart package contract after historical recovery. Consumers using `package:ky_project_core/ky_project_core.dart` retain the same public import paths.

No identifiers, enum names, persisted keys, constructors or serialization contracts are changed.

## Scope deliberately deferred

- `ProjectDateRange` still accepts `DateTime`; replacing it with a strict civil-date value requires a separate migration design and consumer audit.
- No new schedule types are added here. The generic schedule aggregate belongs in the separately reserved `ky_project_schedule` capability.
- No changes are made to Gantt, Scrumboard, Project Management or Construction.
- Host-coupled adapters remain optional. The standalone `ky_project_core` package can now be resolved and tested without a Flutter workspace; `ky_dashboard_project` and `ky_project_sqlite` still require their host-owned Alhambra path dependencies and must not be treated as standalone-resolvable.

## Acceptance evidence

The workflow must pass on this branch before the package is called verified. This change does not claim tests or analyzer success based on source inspection.
