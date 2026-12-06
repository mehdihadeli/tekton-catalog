#!/usr/bin/env bash
# Checks every task and pipeline file before anything is pushed. Requires yq (v4) on PATH.
set -euo pipefail

CATALOG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
errors=0

fail() {
  echo "ERROR: $*" >&2
  errors=$((errors + 1))
}

if ! command -v yq >/dev/null 2>&1; then
  echo "yq is required to validate the catalog" >&2
  exit 1
fi

shopt -s nullglob
files=("${CATALOG_DIR}"/tasks/*.yaml "${CATALOG_DIR}"/pipelines/*.yaml)
if [[ ${#files[@]} -eq 0 ]]; then
  echo "No tasks or pipelines files found in ${CATALOG_DIR}" >&2
  exit 1
fi

for file in "${files[@]}"; do
  kind_dir="$(basename "$(dirname "$file")")"
  name="$(basename "$file" .yaml)"

  case "$kind_dir" in
    tasks) expected_kind="Task" ;;
    pipelines) expected_kind="Pipeline" ;;
    *)
      fail "${file}: unsupported directory '${kind_dir}'"
      continue
      ;;
  esac

  actual_kind="$(yq -r '.kind' "$file")"
  actual_name="$(yq -r '.metadata.name' "$file")"
  api_version="$(yq -r '.apiVersion' "$file")"

  [[ "$actual_kind" == "$expected_kind" ]] || fail "${file}: kind is '${actual_kind}', expected '${expected_kind}'"
  [[ "$actual_name" == "$name" ]] || fail "${file}: metadata.name is '${actual_name}', expected '${name}'"
  [[ "$api_version" == tekton.dev/* ]] || fail "${file}: apiVersion '${api_version}' is not a Tekton API"
done

if [[ $errors -gt 0 ]]; then
  echo "Catalog validation failed with ${errors} error(s)" >&2
  exit 1
fi

echo "Catalog validation passed"
