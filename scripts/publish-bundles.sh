#!/usr/bin/env bash
# Publishes the shared Tekton catalog as OCI bundles to GitHub Container Registry.
# Run after `echo $GITHUB_TOKEN | docker login ghcr.io -u <user> --password-stdin`.
# Bundle refs in dotnet-ci.yaml and the application .tekton/ci.yaml must match these repositories and tags.
set -euo pipefail

REGISTRY="${REGISTRY:-ghcr.io/mehdihadeli/tekton-catalog}"
PLATFORM_TAG="${PLATFORM_TAG:-0.1.0}"
THIRDPARTY_TAG="${THIRDPARTY_TAG:-0.9}"

CATALOG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v tkn >/dev/null 2>&1; then
  echo "tkn is required to push Tekton bundles" >&2
  exit 1
fi

push_bundle() {
  local repo="$1" tag="$2" file="$3"
  tkn bundle push "${REGISTRY}/${repo}:${tag}" -f "${CATALOG_DIR}/${file}"
  echo "Published ${REGISTRY}/${repo}:${tag}"
}

push_bundle "third-party/tektoncd-catalog/tasks/git-clone" "${THIRDPARTY_TAG}" "third-party/tektoncd-catalog/task/git-clone/0.9/git-clone.yaml"
push_bundle "platfrom-catalog/tasks/dotnet-build" "${PLATFORM_TAG}" "platfrom-catalog/tasks/dotnet-build.yaml"
push_bundle "platfrom-catalog/pipelines/dotnet-ci" "${PLATFORM_TAG}" "platfrom-catalog/pipelines/dotnet-ci.yaml"
