#!/usr/bin/env bash
# Publishes the shared Tekton catalog as OCI bundles to the local registry.
# Run from Git Bash after `docker login host.k3d.internal:3000`.
# Tags must match the bundle references in pipelines/dotnet-ci.yaml and the application .tekton/ci.yaml.
set -euo pipefail

REGISTRY="${REGISTRY:-host.k3d.internal:3000/admin}"
PLATFORM_TAG="${PLATFORM_TAG:-0.1.0}"
THIRDPARTY_TAG="${THIRDPARTY_TAG:-git-clone-0.9}"

CATALOG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v tkn >/dev/null 2>&1; then
  echo "tkn is required to push Tekton bundles" >&2
  exit 1
fi

# Bundle limit is 20 layers; the third-party list is explicit so only reviewed versions ship.
THIRDPARTY_FILES=(
  "${CATALOG_DIR}/third-party/tektoncd-catalog/task/git-clone/0.9/git-clone.yaml"
)
PLATFORM_FILES=(
  "${CATALOG_DIR}"/platfrom-catalog/tasks/*.yaml
  "${CATALOG_DIR}"/platfrom-catalog/pipelines/*.yaml
)

THIRDPARTY_ARGS=()
for file in "${THIRDPARTY_FILES[@]}"; do THIRDPARTY_ARGS+=(-f "$file"); done
tkn bundle push "${REGISTRY}/tekton-thirdparty-catalog:${THIRDPARTY_TAG}" "${THIRDPARTY_ARGS[@]}"

PLATFORM_ARGS=()
for file in "${PLATFORM_FILES[@]}"; do PLATFORM_ARGS+=(-f "$file"); done
tkn bundle push "${REGISTRY}/tekton-platform-catalog:${PLATFORM_TAG}" "${PLATFORM_ARGS[@]}"

echo "Published:"
echo "  ${REGISTRY}/tekton-thirdparty-catalog:${THIRDPARTY_TAG}"
echo "  ${REGISTRY}/tekton-platform-catalog:${PLATFORM_TAG}"
echo "Pin the digests in production: tkn bundle push prints them; reference bundle@sha256:... instead of tags."
