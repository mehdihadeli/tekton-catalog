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

The pipeline uses the upstream `git-clone` 0.9 task from `ghcr.io/tektoncd/catalog`, so this repository does not vendor it.

## Application Contract

The pipeline requires `repo-url` and `revision`. `project-directory` defaults to `src`, and `sdk-image` defaults to `mcr.microsoft.com/dotnet/sdk:10.0`.

| Workspace | Contents |
| --- | --- |
| `shared-workspace` | Per-run PVC; the cloned source is stored under `source/` |

## Bundles

All resources share one version. Each release publishes every task and pipeline under the same version, even if only one of them changed.

| Bundle | Contents | Reference |
| --- | --- | --- |
| `pipelines/dotnet-ci:0.1.0` | `dotnet-ci` pipeline | `ghcr.io/mehdihadeli/tekton-catalog/pipelines/dotnet-ci:0.1.0` |
| `tasks/dotnet-build:0.1.0` | `dotnet-build` task | `ghcr.io/mehdihadeli/tekton-catalog/tasks/dotnet-build:0.1.0` |

The upstream `git-clone` task is consumed directly from `ghcr.io/tektoncd/catalog/upstream/tasks/git-clone:0.9`.

The catalog is versioned as one unit, like a NuGet solution with a shared version. The release tag is `v<semver>`:

```bash
git tag v0.1.0
git push origin v0.1.0
```

Pushing a tag runs `publish-bundles` with `release`, which publishes every resource as `<kind>/<name>:<semver>` and refuses to run if any of those versions already exists. Every push to `main` runs it with `commit`, which publishes every resource under the full commit SHA, e.g. `tasks/dotnet-build:<sha>`. A push to `main` without a tag therefore produces commit-SHA bundles only, with no version bundle. Locally, run `bash scripts/publish-bundles.sh release v0.1.0` or `bash scripts/publish-bundles.sh commit <sha>` with `tkn` and `docker` installed and `docker login ghcr.io` done. Consumers reference resources with `resolver: bundles` and never with PaC annotations or Git branch URLs. Replace tags with digests for production.

See [application setup](../dotnet-tekton-sample/readme.md). The separate GitOps repository contains only runtime desired state.
<!-- end -->
