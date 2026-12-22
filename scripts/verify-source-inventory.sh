#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_ROOT="${1:?usage: verify-source-inventory.sh <source-checkout> <source-commit>}"
SOURCE_COMMIT="${2:?usage: verify-source-inventory.sh <source-checkout> <source-commit>}"
cd "$ROOT"

if ! git -C "$SOURCE_ROOT" cat-file -e "${SOURCE_COMMIT}^{commit}"; then
  echo "Pinned Project source commit is unavailable: $SOURCE_COMMIT" >&2
  exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Compare every file and directory path, not just a count. Keep the destination
# workflow, verifier and provenance note outside the imported source inventory.
git -C "$SOURCE_ROOT" ls-tree -r -t --name-only "$SOURCE_COMMIT" -- modules/project \
  | sed 's#^modules/project/##' | sort > "$tmp/source-paths"

find . -mindepth 1 \
  \( -path './.git' -o -path './.github' -o -path './scripts' \) -prune -o \
  -not -name 'SOURCE_PROVENANCE.md' -printf '%P\n' \
  | sort > "$tmp/destination-paths"

if ! diff -u "$tmp/source-paths" "$tmp/destination-paths"; then
  echo "Destination paths do not exactly match the pinned Project source tree." >&2
  exit 1
fi

expected_files="$(git -C "$SOURCE_ROOT" ls-tree -r --name-only "$SOURCE_COMMIT" -- modules/project | wc -l | tr -d ' ')"
actual_files="$(find . -type f ! -path './.git/*' ! -path './.github/*' ! -path './scripts/*' ! -name 'SOURCE_PROVENANCE.md' | wc -l | tr -d ' ')"

if [[ "$actual_files" -ne "$expected_files" ]]; then
  echo "Expected $expected_files source files; found $actual_files." >&2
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
    echo "Missing required historical source path: $required" >&2
    exit 1
  fi
done

if ! grep -q "$SOURCE_COMMIT" SOURCE_PROVENANCE.md; then
  echo "Source provenance does not contain the pinned source commit." >&2
  exit 1
fi

echo "M36 source inventory verified: $(wc -l < "$tmp/source-paths" | tr -d ' ') paths and $actual_files files."
