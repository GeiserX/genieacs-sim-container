# User Journeys Report

Date: 2026-12-14
Repository: `GeiserX/genieacs-sim-container`
Target: Local Docker build of `feat/upgrade-and-tidy` (Docker Engine 29.5.2, `linux/aarch64`)

## Surfaces and Personas

| Surface | Entry point | Origin |
|---|---|---|
| Docker CLI (default and env vars) | `docker run drumsergio/genieacs-sim-container` | README, `docs/getting-started.md`, `--help` |
| Docker CLI (direct and legacy flags) | `docker run ... -u ...` and `./genieacs-sim ...` | `docs/usage.md`, `--help` |
| Docker Compose | `docker compose up -d` | README, `docker-compose.yml` |
| Documentation | `README.md`, `docs/getting-started.md`, `docs/usage.md` | Repository root |

Personas walked:

- New user: inspects `--help` and runs the container with zero arguments against a reachable `genieacs` host on port `7547`.
- Advanced user: configures multiple devices, switches to `SIM_DATA_MODEL=tr181`, mounts a custom JSON data model from a throwaway sandbox outside the repository, and uses direct CLI flags.
- Error-recovery user: passes invalid environment variables and invalid CLI flags and checks exit codes and error messages.

## Journeys walked

| Journey | Surface | Outcome | Evidence |
|---|---|---|---|
| Print usage and version | Docker CLI | Done | `docker run --rm genieacs-sim-container:test --help` exited `0` and listed all 5 env vars and built-in models. `--version` printed `0.9.0`. |
| Zero-arg default run against `genieacs:7547` | Docker CLI | Done | Container started as UID `1000` (`node`), printed `Simulator 000000 started`, and mock ACS logged `RECV serial=000000 product=BM632w mfg=Huawei Technologies Co., Ltd.`. |
| Multi-device TR-098 via env vars | Docker CLI | Done | `SIM_PROCESSES=2 SIM_SERIAL=42 SIM_WAIT=100` sent CWMP Informs for `000042` and `000043` (`tr098=true tr181=false`). |
| Built-in TR-181 model via env vars | Docker CLI | Done | `SIM_DATA_MODEL=tr181 SIM_SERIAL=700` sent CWMP Inform for `000700` (`product=TR181-GW tr098=false tr181=true`). |
| Custom mounted JSON model (3 devices) | Docker CLI | Done | Mounted `custom-cpe.json` from throwaway sandbox (`SIM_PROCESSES=3 SIM_SERIAL=500`). Mock ACS logged `000500`, `000501`, and `000502` with `product=ACME-9000 mfg=Acme Corp`. |
| Direct CLI flags and legacy `./genieacs-sim` | Docker CLI | Done | Both `-u ... -p 1 -s 99` and `./genieacs-sim -u ... -p 1 -s 88` delivered CWMP Informs for `000099` and `000088`. |
| Clean `SIGTERM` shutdown | Docker CLI | Done | `docker stop -t 5` stopped the running simulator in `0s`. |
| Invalid env vars and CLI flags | Docker CLI | Done | All 7 invalid env var cases (`ACS_URL`, `SIM_PROCESSES`, `SIM_WAIT`, `SIM_SERIAL` overflow, missing `SIM_DATA_MODEL`) and 2 invalid CLI cases (`--bogus-flag`, `-u not-a-url`) exited `1` with actionable error messages. |

## Findings

1. Fixed (test harness portability): initial `scripts/test-image.sh` bind-mounted a file from `mktemp -d` (`/var/folders/...`), which failed on macOS Docker VMs that do not share `/var/folders`. Switched the mock ACS to inline `node -e`, removing the host bind mount dependency.
2. Fixed (test assertion precision): substring match `Device.DeviceInfo.` matched TR-098's `InternetGatewayDevice.DeviceInfo.`. Tightened assertions to `<Name>Device.DeviceInfo.` and `<Name>InternetGatewayDevice.DeviceInfo.`.
3. Minor upstream notice (not modified): upstream `zaidka/genieacs-sim` logs a Node.js `DEP0169` deprecation warning for `url.parse()` on Node 26. This comes from upstream `simulator.js` and does not block CWMP Inform delivery.

## Unverified areas

- Live full-stack `docker compose up -d` against a real `drumsergio/genieacs` + MongoDB container was not run locally because the local Docker CLI on this host lacks the `compose` plugin. GitHub Actions CI validates `docker compose config --quiet`.
- `linux/amd64` runtime execution was not run locally on this `aarch64` Mac. GitHub Actions `ubuntu-latest` CI builds and tests `linux/amd64`.

## What held

- Zero-arg default execution (`http://genieacs:7547/`) and legacy `./genieacs-sim` invocation both worked without changes to callers.
- Both TR-098 and TR-181 models, plus a custom mounted JSON model, delivered valid SOAP `cwmp:Inform` envelopes and accepted `cwmp:InformResponse`.
- All temporary containers, networks, images, and sandbox directories were deleted after the walk.

## What an agent cannot judge

- How clear the documentation and `--help` output feel to a first-time TR-069 operator.
- Real-world interoperability with proprietary ACS implementations beyond GenieACS.

## Feedback Prompt

Tell us where you paused, guessed, waited, or saw a result you did not trust.
