# Tekton .NET Build Catalog

Reusable Tekton resources for .NET applications. The CI and CD pipelines are ports of the GitHub Actions `dotnet-ci` and `dotnet-cd` reusable workflows in `gha-workflows`.

## Pipelines

| Pipeline | Purpose | Credentials |
| --- | --- | --- |
| [dotnet-ci](pipelines/dotnet-ci.yaml) | Gitleaks, Semgrep, Hadolint, kube-linter, version calculation, restore, format, build, test, publish, SBOM and vulnerability scan, Buildah image build, Trivy image scan, optional Sonar, cosign signing, Dependency-Track upload, Slack notification | `ghcr-registry`, `registry-credentials`, optional `cosign-key`, `dependency-track-credentials`, `sonar-*`, `slack-webhook` |
| [dotnet-cd](pipelines/dotnet-cd.yaml) | Cosign verification, GitOps image promotion, Argo CD sync and wait, smoke test, k6 load test, optional ZAP baseline scan | `ghcr-registry`, `git-credentials`, `cosign-pub` |

## Tasks

| Task | Contract |
| --- | --- |
| [dotnet-restore](tasks/dotnet-restore.yaml) | `dotnet restore --locked-mode` |
| [dotnet-format](tasks/dotnet-format.yaml) | `dotnet format` style and analyzer verification |
| [dotnet-build](tasks/dotnet-build.yaml) | Release build with warnings as errors and code-style enforcement |
| [dotnet-test](tasks/dotnet-test.yaml) | Runs the test project and writes TRX results to `artifacts/test-results` |
| [dotnet-publish](tasks/dotnet-publish.yaml) | Publishes to `artifacts/publish` |
| [calculate-version](tasks/calculate-version.yaml) | Nerdbank.GitVersioning; results `version`, `assembly-version`, `informational-version`, `docker-tag` |
| [semgrep](tasks/semgrep.yaml) | Static analysis; SARIF to `artifacts/security/semgrep.sarif` |
| [cosign-sign](tasks/cosign-sign.yaml) | Key-based image signing |
| [cosign-verify](tasks/cosign-verify.yaml) | Key-based signature verification |
| [dependency-track-upload](tasks/dependency-track-upload.yaml) | Uploads a CycloneDX SBOM |
| [gitops-promote](tasks/gitops-promote.yaml) | Updates the first `image:` line of a manifest and pushes the commit |
| [k6-load](tasks/k6-load.yaml) | Runs a k6 script against a deployed URL |
| [zap-baseline](tasks/zap-baseline.yaml) | OWASP ZAP passive baseline scan |

Reused upstream tasks come from the `tektoncd/catalog` git repository at commit `112374ce1262b133a77300bd8133445722605e04`, pinned with the git resolver: `gitleaks`, `hadolint`, `kube-linter`, `syft`, `grype`, `buildah`, `trivy-scanner`, `sonarqube-scanner`, `argocd-task-sync-and-wait`, and `curl`. The upstream `git-clone` 0.9 and `send-to-webhook-slack` 0.2 tasks are consumed from `ghcr.io/tektoncd/catalog/upstream/tasks`.

## Application Contract

`dotnet-ci` requires `repo-url`, `revision`, and `image-name`. `project-directory` defaults to `src`, `test-project-directory` to `tests`, `iac-directory` to `deployments`, `dockerfile` to `Dockerfile`, and `sdk-image` to `mcr.microsoft.com/dotnet/sdk:10.0`. Optional stages are enabled with `enable-sonar`, `enable-signing`, `enable-dependency-track`, and `notify-slack`, each set to `"true"` or `"false"`.

| Workspace | Contents |
| --- | --- |
| `shared-workspace` | Per-run PVC; the cloned source is stored under `source/` |
| `registry-credentials` | Optional. Secret with key `config.json` for pushing the candidate image |
| `cosign-key` | Optional. Secret with keys `cosign.key` and `cosign.password` |
| `dependency-track-credentials` | Optional. Secret with key `api-key` |
| `sonar-settings`, `sonar-credentials` | Optional. Sonar settings and credentials |

`dotnet-cd` requires `image` (with digest), `gitops-repo-url`, `manifest-path`, `argocd-application`, and `target-url`.

## Bundles

All resources share one version. Each release publishes every task and pipeline under the same version, even if only one of them changed.

| Bundle | Contents | Reference |
| --- | --- | --- |
| `pipelines/dotnet-ci:0.2.1` | `dotnet-ci` pipeline | `ghcr.io/mehdihadeli/tekton-catalog/pipelines/dotnet-ci:0.2.1` |
| `pipelines/dotnet-cd:0.2.1` | `dotnet-cd` pipeline | `ghcr.io/mehdihadeli/tekton-catalog/pipelines/dotnet-cd:0.2.1` |
| `tasks/<name>:0.2.1` | Each task under `tasks/` | `ghcr.io/mehdihadeli/tekton-catalog/tasks/<name>:0.2.1` |

The `0.2.1` release is the current lockstep release. The `0.1.0` tag still exists and references the old `dotnet-build` and `dotnet-ci` bundles.

The upstream `git-clone` task is consumed directly from `ghcr.io/tektoncd/catalog/upstream/tasks/git-clone:0.9`.

The catalog is versioned as one unit, like a NuGet solution with a shared version. The release tag is `v<semver>`:

```bash
git tag v0.1.0
git push origin v0.1.0
```

Pushing a tag runs `publish-bundles` with `release`, which publishes every resource as `<kind>/<name>:<semver>` and refuses to run if any of those versions already exists. Every push to `main` runs it with `commit`, which publishes every resource under the full commit SHA, e.g. `tasks/dotnet-build:<sha>`. A push to `main` without a tag therefore produces commit-SHA bundles only, with no version bundle. Locally, run `bash scripts/publish-bundles.sh release v0.1.0` or `bash scripts/publish-bundles.sh commit <sha>` with `tkn` and `docker` installed and `docker login ghcr.io` done. Consumers reference resources with `resolver: bundles` and never with PaC annotations or Git branch URLs. Replace tags with digests for production.

See [application setup](../dotnet-tekton-sample/readme.md). The separate GitOps repository contains only runtime desired state.
<!-- end -->
