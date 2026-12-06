#!/usr/bin/env bash
# Publishes catalog resources as OCI bundles to GitHub Container Registry.
#   release v<semver>  publishes every tasks/*.yaml and pipelines/*.yaml as <registry>/<kind>/<name>:<semver> (run for a git tag).
#                      Refuses to overwrite any version that already exists.
#   commit <sha>       publishes every tasks/*.yaml and pipelines/*.yaml as <registry>/<kind>/<name>:<sha>.
# Requires tkn and docker on PATH, with `docker login ghcr.io` done beforehand.
set -euo pipefail

REGISTRY="${REGISTRY:-ghcr.io/mehdihadeli/tekton-catalog}"
CATALOG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

mode="${1:-}"
arg="${2:-}"
if [[ -z "$mode" || -z "$arg" ]]; then
  echo "usage: $0 release v<semver> | commit <sha>" >&2
  exit 1
fi

for tool in tkn docker; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "$tool is required to publish Tekton bundles" >&2
    exit 1
  fi
done

tag_exists() {
  docker manifest inspect "$1" >/dev/null 2>&1
}

push_bundle() {
  local ref="$1" file="$2"
  tkn bundle push "$ref" -f "$file"
  echo "Published $ref"
}

resource_files() {
  shopt -s nullglob
  printf '%s\n' "${CATALOG_DIR}"/tasks/*.yaml "${CATALOG_DIR}"/pipelines/*.yaml
}

resource_repo() {
  local file="$1" kind name
  kind="$(basename "$(dirname "$file")")"
  name="$(basename "$file" .yaml)"
  echo "${REGISTRY}/${kind}/${name}"
}

publish_release() {
  local tag="$1"
  if [[ ! "$tag" =~ ^v([0-9]+\.[0-9]+\.[0-9]+.*)$ ]]; then
    echo "Tag '$tag' must look like v<semver>" >&2
    exit 1
  fi

  local version="${BASH_REMATCH[1]}" file repo
  local files
  files="$(resource_files)"
  if [[ -z "$files" ]]; then
    echo "no resources found under tasks/ or pipelines/" >&2
    exit 1
  fi

  # Check every resource before pushing any, so a conflict does not leave a partial release.
  while IFS= read -r file; do
    repo="$(resource_repo "$file")"
    if tag_exists "${repo}:${version}"; then
      echo "${repo}:${version} already exists, refusing to overwrite (create a new version tag)" >&2
      exit 1
    fi
  done <<< "$files"

  while IFS= read -r file; do
    push_bundle "$(resource_repo "$file"):${version}" "$file"
  done <<< "$files"
}

publish_commit() {
  local sha="$1" file

  while IFS= read -r file; do
    push_bundle "$(resource_repo "$file"):${sha}" "$file"
  done < <(resource_files)
}

case "$mode" in
  release) publish_release "$arg" ;;
  commit) publish_commit "$arg" ;;
  *)
    echo "unknown mode '${mode}', expected 'release' or 'commit'" >&2
    exit 1
    ;;
esac
