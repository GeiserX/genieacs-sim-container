# Usage

The container wraps upstream [genieacs-sim](https://github.com/zaidka/genieacs-sim), pinned to commit `be391cab6d586a1e98cd65e57f7cd7ae715be791` at build time.

Run `docker run --rm drumsergio/genieacs-sim-container:1.1.0 --help` to print the built-in usage summary.

## Environment variables

When you run the container with no CLI arguments, the entrypoint validates these environment variables and passes them to `genieacs-sim`:

| Variable | Default | Validation | What it sets |
|---|---|---|---|
| `ACS_URL` | `http://genieacs:7547/` | Must start with `http://` or `https://` and include a host | Target ACS CWMP URL (`-u`) |
| `SIM_PROCESSES` | `1` | Integer `>= 1` | Number of simulated CPE devices (`-p`) |
| `SIM_WAIT` | `1000` | Integer `>= 0` | Milliseconds to wait between starting each device (`-w`) |
| `SIM_SERIAL` | `0` | Integer `>= 0` and `SIM_SERIAL + SIM_PROCESSES <= 1000000` | Starting serial number offset (`-s`) |
| `SIM_DATA_MODEL` | `tr098` | `tr098`, `tr181`, or a readable file path | Data model template (`-m`) |

Invalid values print an error message to `stderr` and exit with status `1` before starting Node.js.

## Direct CLI flags

You can pass `genieacs-sim` flags directly instead of using environment variables:

| Flag | Default in upstream | What it does |
|---|---|---|
| `-u, --acs-url <url>` | `http://127.0.0.1:7547/` | ACS URL to contact. When omitted, the entrypoint injects `ACS_URL` (`http://genieacs:7547/`). |
| `-p, --processes <count>` | `1` | Number of devices to simulate, one worker process each. |
| `-w, --wait <ms>` | `1000` | Delay between starting each device. |
| `-s, --serial <offset>` | `0` | Serial number offset. Devices receive 6-digit serials (`000000`, `000001`, ...). |
| `-m, --data-model <file>` | Upstream TR-098 CSV | Path to a CSV or JSON data model file. |
| `-V, --version` | - | Print the upstream simulator version. |
| `-h, --help` | - | Print container usage and exit. |

Legacy invocations that prefix the command with `./genieacs-sim` still work unchanged:

```bash
docker run -d --name genieacs-sim \
  drumsergio/genieacs-sim-container:1.1.0 \
  ./genieacs-sim -u http://acs.example.com:7547/ -p 10
```

## Simulate multiple devices

```bash
docker run -d --name genieacs-sim \
  -e ACS_URL=http://acs.example.com:7547/ \
  -e SIM_PROCESSES=20 \
  -e SIM_SERIAL=1000 \
  -e SIM_WAIT=500 \
  drumsergio/genieacs-sim-container:1.1.0
```

This starts 20 devices with serials `001000` through `001019`, 500 ms apart. Upstream restarts any worker process that exits after 10 seconds.

## Built-in and custom data models

Two data models are bundled inside the image:

- `tr098` (default): upstream TR-098 `InternetGatewayDevice` CSV (Huawei BM632w).
- `tr181`: sample TR-181 `Device:2` home gateway CSV (`models/tr181-gateway.csv`).

To simulate TR-181 devices:

```bash
docker run -d --name genieacs-sim \
  -e ACS_URL=http://acs.example.com:7547/ \
  -e SIM_DATA_MODEL=tr181 \
  drumsergio/genieacs-sim-container:1.1.0
```

To use your own CSV or JSON data model, mount it read-only and point `SIM_DATA_MODEL` (or `-m`) to the mounted path:

```bash
docker run -d --name genieacs-sim \
  -v "$PWD/my-model.csv:/models/my-model.csv:ro" \
  -e ACS_URL=http://acs.example.com:7547/ \
  -e SIM_DATA_MODEL=/models/my-model.csv \
  drumsergio/genieacs-sim-container:1.1.0
```

CSV files must have the columns `Parameter`, `Object`, `Writable`, `Value`, and `Value type`.

## Runtime notes

- The container runs as the non-root `node` user (UID 1000). Ensure any mounted data model file is world-readable or readable by UID 1000.
- `tini` runs as PID 1 so `docker stop` shuts the simulator down immediately on `SIGTERM`.
- Node.js verifies TLS certificates against the Alpine system CA bundle (`NODE_OPTIONS=--use-openssl-ca`).
