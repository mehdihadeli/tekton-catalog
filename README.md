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
| [gitleaks](tasks/gitleaks.yaml) | Secret scanning; report to `artifacts/security/gitleaks.json` (deprecated upstream, image pinned by digest) |
| [hadolint](tasks/hadolint.yaml) | Dockerfile linting for `dockerfile-path` |
| [kube-linter](tasks/kube-linter.yaml) | Kubernetes manifest linting for `manifest` |
| [syft](tasks/syft.yaml) | SBOM generation (CycloneDX) for `source-dir` |
| [grype](tasks/grype.yaml) | Vulnerability scan of the SBOM (deprecated upstream, image pinned by digest) |
| [buildah](tasks/buildah.yaml) | Rootless-style image build and push; `TLSVERIFY` toggles registry TLS checks; results `IMAGE_DIGEST` and `IMAGE_URL` |
| [trivy-scanner](tasks/trivy-scanner.yaml) | Trivy image vulnerability scan |
| [sonarqube-scanner](tasks/sonarqube-scanner.yaml) | SonarQube analysis (deprecated upstream, image pinned by digest) |
| [argocd-task-sync-and-wait](tasks/argocd-task-sync-and-wait.yaml) | Argo CD application sync and wait; reads `argocd-env-configmap` and `argocd-env-secret` |
| [curl](tasks/curl.yaml) | HTTP smoke test against `url` |

The ten tasks above are local copies of the latest upstream `tektoncd/catalog` task versions at commit `112374ce1262b133a77300bd8133445722605e04`, converted to `tekton.dev/v1`. They are published with this catalog so pipelines resolve them from the `bundles` resolver and do not need GitHub access at run time. The upstream `git-clone` 0.9 and `send-to-webhook-slack` 0.2 tasks are still consumed from `ghcr.io/tektoncd/catalog/upstream/tasks`.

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
| `pipelines/dotnet-ci:0.3.9` | `dotnet-ci` pipeline | `ghcr.io/mehdihadeli/tekton-catalog/pipelines/dotnet-ci:0.3.9` |
| `pipelines/dotnet-cd:0.3.9` | `dotnet-cd` pipeline | `ghcr.io/mehdihadeli/tekton-catalog/pipelines/dotnet-cd:0.3.9` |
| `tasks/<name>:0.3.9` | Each task under `tasks/` | `ghcr.io/mehdihadeli/tekton-catalog/tasks/<name>:0.3.9` |

The `0.3.9` release is the current lockstep release. `grype` runs with `GRYPE_DB_VALIDATE_AGE=false`. The image's auto-update fetches the newest vulnerability database Anchore publishes, and that feed has not published one since March 2026, so grype's five-day age check rejected it even after a successful update. Disabling only the age check keeps the auto-update, and the scan then uses the newest database available. The `0.3.8` release tried a `grype db update` step with a shared cache directory, which did not help because the feed itself was stale. The `0.3.7` release added the `grype db update` step before the scan, because the grype image ships a vulnerability database that grype refuses to load once it is older than five days (the run failed with "built 39 weeks ago"). The `0.3.6` release is the previous lockstep release. `0.3.5` published `dotnet-restore` with an array `extra-projects` param, but Tekton rejects array param expansion inside a step `script` (the run failed with "variable type invalid"). `0.3.6` makes `extra-projects` a space-separated string, so the restore script can loop over it. Without the extra restore, `dotnet-test` runs with `--no-restore` and fails with NETSDK1004 because the test project's `project.assets.json` was never generated. The `0.3.4` release calls `kube-linter` by its absolute path (`/kube-linter`), because the stackrox image does not put the binary on the step's PATH. The `0.3.3` release fixes gitleaks by creating the report directory before the scan, so a clean scan no longer fails. The `0.3.2` release runs every task in `dotnet-ci` strictly in order, shares a NuGet package cache inside the workspace so `--no-restore` steps can find packages restored by `dotnet-restore`, and uses a tag instead of a digest for the `kube-linter` image that containerd could not unpack. The `0.3.1` release made `cosign-sign` and `dependency-track-upload` workspaces optional. The `0.2.1` release still references the git resolver for the ten upstream tasks listed above.

The upstream `git-clone` task is consumed directly from `ghcr.io/tektoncd/catalog/upstream/tasks/git-clone:0.9`.

The catalog is versioned as one unit, like a NuGet solution with a shared version. The release tag is `v<semver>`:

```bash
git tag v0.1.0
git push origin v0.1.0
```

Pushing a tag runs `publish-bundles` with `release`, which publishes every resource as `<kind>/<name>:<semver>` and refuses to run if any of those versions already exists. Every push to `main` runs it with `commit`, which publishes every resource under the full commit SHA, e.g. `tasks/dotnet-build:<sha>`. A push to `main` without a tag therefore produces commit-SHA bundles only, with no version bundle. Locally, run `bash scripts/publish-bundles.sh release v0.1.0` or `bash scripts/publish-bundles.sh commit <sha>` with `tkn` and `docker` installed and `docker login ghcr.io` done. Consumers reference resources with `resolver: bundles` and never with PaC annotations or Git branch URLs. Replace tags with digests for production.

See [application setup](../dotnet-tekton-sample/readme.md). The separate GitOps repository contains only runtime desired state.
<!-- end -->
