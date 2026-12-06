# Tekton .NET Build Catalog

Minimal Tekton resources for cloning and building .NET applications hosted in Gitea.

## Pipelines

| Pipeline | Purpose | Credentials |
| --- | --- | --- |
| [dotnet-ci](pipelines/dotnet-ci.yaml) | Clone a repository and build its .NET project | None for public source |

## Tasks

| Task | Contract |
| --- | --- |
| [dotnet-build](tasks/dotnet-build.yaml) | Configurable SDK/directory; Release build with warnings as errors |

The pipeline uses the upstream `git-clone` 0.9 task, copied into the third-party bundle.

## Application Contract

The pipeline requires `repo-url` and `revision`. `project-directory` defaults to `src`, and `sdk-image` defaults to `mcr.microsoft.com/dotnet/sdk:10.0`.

| Workspace | Contents |
| --- | --- |
| `shared-workspace` | Per-run PVC; the cloned source is stored under `source/` |

## Bundles

| Bundle | Contents | Reference |
| --- | --- | --- |
| `third-party/tektoncd-catalog/tasks/git-clone:0.9` | upstream `git-clone` 0.9 task | `ghcr.io/mehdihadeli/tekton-catalog/third-party/tektoncd-catalog/tasks/git-clone:0.9` |
| `platfrom-catalog/tasks/dotnet-build:0.1.0` | `dotnet-build` task | `ghcr.io/mehdihadeli/tekton-catalog/platfrom-catalog/tasks/dotnet-build:0.1.0` |
| `platfrom-catalog/pipelines/dotnet-ci:0.1.0` | `dotnet-ci` pipeline | `ghcr.io/mehdihadeli/tekton-catalog/platfrom-catalog/pipelines/dotnet-ci:0.1.0` |

Bundles are published to GitHub Container Registry by the `publish-bundles` GitHub Actions workflow on `v*` tags, or manually with `bash scripts/publish-bundles.sh`. Consumers reference resources with `resolver: bundles` and never with PaC annotations or Git branch URLs. Replace tags with digests for production.

See [application setup](../dotnet-tekton-sample/readme.md). The separate GitOps repository contains only runtime desired state.
<!-- end -->
