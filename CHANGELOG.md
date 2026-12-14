# Changelog

All notable changes to this project are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-14

### Added

- Entrypoint wrapper (`scripts/docker-entrypoint.sh`) with `--help`, environment variable configuration (`ACS_URL`, `SIM_PROCESSES`, `SIM_WAIT`, `SIM_SERIAL`, `SIM_DATA_MODEL`), input validation, direct CLI flag passthrough, and legacy `./genieacs-sim` command compatibility.
- Sample TR-181 (`Device:2`) gateway data model (`models/tr181-gateway.csv`), selectable with `SIM_DATA_MODEL=tr181`.
- Standalone `docker-compose.yml` pairing MongoDB, GenieACS, and `genieacs-sim`.
- PR CI workflow (`.github/workflows/ci.yml`) running Hadolint, ShellCheck, Compose validation, and end-to-end Docker CWMP Inform tests (`scripts/test-image.sh`).
- `.dockerignore` and `.hadolint.yaml` to shrink the build context and enforce Dockerfile lint rules.
- OCI standard image labels (`org.opencontainers.image.*`).
- Audit and end-to-end verification reports (`docs/tidy-report.md`, `docs/user-journeys.md`).

### Changed

- Switched `Dockerfile` to a multi-stage build on `node:26-alpine` without `git`, `.git`, or npm cache in the runtime image. Image size dropped from 78.8 MB to 68.5 MB, and build context dropped from 572 kB to 15 kB.
- Pinned upstream `zaidka/genieacs-sim` build source to commit `be391cab6d586a1e98cd65e57f7cd7ae715be791` via `GENIEACS_SIM_REF` build arg.
- Switched runtime execution from `root` to the non-root `node` user (UID 1000).
- Added `tini` as PID 1 init for immediate `SIGTERM` shutdown.
- Added least-privilege `permissions: contents: read` to `.github/workflows/docker-publish.yml`.
- Cleaned up `.gitignore` and refreshed `README.md`, `CLAUDE.md`, `AGENTS.md`, `docs/getting-started.md`, and `docs/usage.md`.

## [1.0.2] - 2026-11-11

### Security

- Upgraded `ca-certificates-bundle` in a dedicated layer and set `NODE_OPTIONS=--use-openssl-ca` so Node.js stops trusting the leaked eMudhra intermediates.

## [1.0.1] - 2026-10-16

### Changed

- Updated base image to `node:26-alpine`.
- Added banner, social preview, and updated documentation links to `genieacs-container`.
- Migrated GitHub Actions workflows to GitHub-hosted `ubuntu-latest` runners and current action major versions.

## [1.0.0] - 2026-03-14

### Added

- Initial multi-arch Docker image (`linux/amd64`, `linux/arm64`) for `zaidka/genieacs-sim`.
- Automated Docker Hub publish and description sync workflows.
