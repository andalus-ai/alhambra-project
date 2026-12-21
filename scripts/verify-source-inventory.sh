#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# The historical snapshot contains 795 files including its root README.
# The README is checked separately below because this repository's root
# README is also the package-family landing page.
expected_counted_files=794
actual_counted_files="$(find . -type f ! -path './.git/*' ! -path './.github/*' ! -path './scripts/*' ! -path './README.md' ! -name 'SOURCE_PROVENANCE.md' | wc -l | tr -d ' ')"

if [[ "$actual_counted_files" -ne "$expected_counted_files" ]]; then
  echo "Expected $expected_counted_files restored source files excluding root README; found $actual_counted_files."
  exit 1
fi

for required in \
  AGENTS.md README.md \
  ky_project_core/pubspec.yaml \
  ky_project_management/pubspec.yaml \
  ky_project/lib/project/task_manage.dart \
  ky_gantt/pubspec.yaml \
  ky_scrumboard/pubspec.yaml \
  construction/README.md; do
  if [[ ! -f "$required" ]]; then
    echo "Missing required historical source path: $required"
    exit 1
  fi
done

if ! grep -q '663fe7b9af984cab5e0e21b1a44774dba757eadc' SOURCE_PROVENANCE.md; then
  echo "Source provenance does not contain the pinned source commit."
  exit 1
fi

echo "M36 source inventory verified: $actual_counted_files files plus the separately checked root README (795 total)."
