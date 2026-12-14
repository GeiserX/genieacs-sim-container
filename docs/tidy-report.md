# Tidy Repo Report

Date: 2026-12-14
Repository: `GeiserX/genieacs-sim-container`
Base commit: `3d09002`

## Coverage

### Mapped scope

- `Dockerfile`, `.dockerignore`, `.hadolint.yaml`
- `scripts/docker-entrypoint.sh`, `scripts/test-image.sh`
- `models/tr181-gateway.csv`
- `docker-compose.yml`
- `.github/workflows/ci.yml`, `.github/workflows/docker-publish.yml`, `.github/workflows/dockerhub-description.yml`, `.github/workflows/stale.yml`, `.github/dependabot.yml`
- `.gitignore`, `README.md`, `CLAUDE.md`, `AGENTS.md`, `CHANGELOG.md`, `docs/getting-started.md`, `docs/usage.md`

### Out of scope

- `.beads/` and `.claude/` (managed Beads tracker hooks and configuration)
- `docs/images/` (binary and SVG branding assets)
- `LICENSE` and `SECURITY.md` (legal and vulnerability policy text)

### Audit lenses run

- Correctness, security, dead weight, structure, boundaries and validation, error handling, build/CI/config, repo hygiene, and living documentation.

## Findings and changes

### Multi-stage Dockerfile and pinned upstream source

- Previous `Dockerfile` installed `git` without `--no-cache`, cloned `master` unpinned, left `.git` and npm cache in the runtime layer, and used the deprecated `LABEL maintainer`.
- Replaced with a two-stage `node:26-alpine` build pinned to `GENIEACS_SIM_REF=be391cab6d586a1e98cd65e57f7cd7ae715be791`, OCI labels, and `.dockerignore`.
- Build context shrank from 572.4 kB to 14.85 kB. Final image size shrank from 78.8 MB to 68.5 MB, with `git` absent from the runtime image.

### Non-root execution and signal handling

- Previous image ran as `root` (UID 0) without an init process, so `SIGTERM` was ignored by Node PID 1.
- Added `tini` as PID 1 and switched runtime execution to `USER node` (UID 1000). `docker stop` now completes in under 1 second.

### Entrypoint wrapper and input validation

- Added [scripts/docker-entrypoint.sh](../scripts/docker-entrypoint.sh) with `--help`, `--version`, validated environment variables (`ACS_URL`, `SIM_PROCESSES`, `SIM_WAIT`, `SIM_SERIAL`, `SIM_DATA_MODEL`), direct CLI flag passthrough, and legacy `./genieacs-sim` passthrough.
- Bundled a TR-181 (`Device:2`) sample CSV ([models/tr181-gateway.csv](../models/tr181-gateway.csv)) selectable via `SIM_DATA_MODEL=tr181`.

### CI workflow and least-privilege permissions

- Added [.github/workflows/ci.yml](../.github/workflows/ci.yml) to lint `Dockerfile` (Hadolint), lint shell scripts (ShellCheck), validate `docker-compose.yml`, and run [scripts/test-image.sh](../scripts/test-image.sh) on every PR.
- Added `permissions: contents: read` to [.github/workflows/docker-publish.yml](../.github/workflows/docker-publish.yml).

### Repo hygiene and living docs

- Replaced unrelated Grunt/Bower/Next.js entries in `.gitignore` with rules matching this repository.
- Added [docker-compose.yml](../docker-compose.yml) and [CHANGELOG.md](../CHANGELOG.md).
- Updated [README.md](../README.md), [CLAUDE.md](../CLAUDE.md), [AGENTS.md](../AGENTS.md), [docs/getting-started.md](getting-started.md), and [docs/usage.md](usage.md).

## Guards added and red proofs

| Guard | Location | Red proof |
|---|---|---|
| Hadolint Dockerfile lint | `.github/workflows/ci.yml` + `.hadolint.yaml` | Fails on unpinned or non-compliant Dockerfile instructions (such as `apk add` without `--no-cache`). |
| ShellCheck static analysis | `.github/workflows/ci.yml` | Verified red locally on a temporary script with an unquoted `$UNQUOTED` variable (`shellcheck` exited non-zero). |
| Compose schema check | `.github/workflows/ci.yml` | `docker compose config --quiet` fails on invalid YAML or service definitions. |
| End-to-end Docker and CWMP Inform suite | `scripts/test-image.sh` + `.github/workflows/ci.yml` | Verified red during development when the mock ACS container could not mount `/var/folders` and when the TR-098 check matched `Device.DeviceInfo.`. All 18 assertions pass after fixes. |

## Contract Inventory

### Before (`3d09002`)

- Zero-arg `docker run` connects to `http://genieacs:7547/` with 1 TR-098 device (`000000`).
- Explicit `./genieacs-sim <flags>` invocation runs upstream simulator with those flags.
- `NODE_OPTIONS=--use-openssl-ca` with updated `ca-certificates-bundle` is set.
- Multi-arch image published to `drumsergio/genieacs-sim-container`.

### After (`feat/upgrade-and-tidy`)

- All items in the before inventory remain unchanged and verified by `scripts/test-image.sh`.
- Additive surface: environment variables (`ACS_URL`, `SIM_PROCESSES`, `SIM_WAIT`, `SIM_SERIAL`, `SIM_DATA_MODEL`), `--help` / `--version`, direct flag passthrough without `./genieacs-sim` prefix, built-in `tr181` data model, non-root `node` execution, and `tini` signal handling.

The before contract matches the after contract with zero breaking changes.
