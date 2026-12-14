#!/bin/sh
set -eu

SIM_DIR="/opt/genieacs-sim"
SIM_BIN="${SIM_DIR}/genieacs-sim"
DEFAULT_TR098_MODEL="${SIM_DIR}/data_model_202BC1-BM632w-8KA8WA1151100043.csv"
DEFAULT_TR181_MODEL="${SIM_DIR}/models/tr181-gateway.csv"

die() {
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage:
  docker run [docker-options] drumsergio/genieacs-sim-container [genieacs-sim-flags]

Environment variables (used when no CLI arguments are passed):
  ACS_URL         ACS CWMP URL to contact (default: http://genieacs:7547/)
  SIM_PROCESSES   Number of simulated CPE devices, >= 1 (default: 1)
  SIM_WAIT        Delay in milliseconds between device starts, >= 0 (default: 1000)
  SIM_SERIAL      Starting serial number offset, >= 0 (default: 0)
  SIM_DATA_MODEL  Built-in model name or path to a CSV/JSON file (default: tr098)

Built-in data models:
  tr098           Upstream TR-098 InternetGatewayDevice CSV (Huawei BM632w)
  tr181           Sample TR-181 Device:2 home gateway CSV

Direct CLI flags (passed straight to genieacs-sim):
  -u, --acs-url <url>        ACS URL to contact
  -p, --processes <count>    Number of devices to simulate
  -w, --wait <ms>            Delay between starting each device
  -s, --serial <offset>      Serial number offset (last 6 digits are used)
  -m, --data-model <file>    Path to a CSV or JSON data model file
  -V, --version              Print genieacs-sim version
  -h, --help                 Show this help message

Examples:
  docker run --rm -e ACS_URL=http://genieacs:7547/ -e SIM_PROCESSES=5 drumsergio/genieacs-sim-container
  docker run --rm -e ACS_URL=http://genieacs:7547/ -e SIM_DATA_MODEL=tr181 drumsergio/genieacs-sim-container
  docker run --rm drumsergio/genieacs-sim-container -u http://acs.example.com:7547/ -p 10 -s 100
EOF
}

is_non_negative_int() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
    *) return 0 ;;
  esac
}

validate_acs_url() {
  url="$1"
  case "$url" in
    http://?* | https://?*) ;;
    *)
      die "ACS_URL must start with http:// or https:// and include a host (got: '${url}')"
      ;;
  esac
}

resolve_data_model() {
  model="$1"
  case "$model" in
    tr098|TR098|tr-098|TR-098)
      printf '%s' "$DEFAULT_TR098_MODEL"
      ;;
    tr181|TR181|tr-181|TR-181)
      printf '%s' "$DEFAULT_TR181_MODEL"
      ;;
    *)
      printf '%s' "$model"
      ;;
  esac
}

# Handle help/version and direct command passthrough.
if [ "$#" -gt 0 ]; then
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    -V|--version)
      exec "$SIM_BIN" --version
      ;;
    ./genieacs-sim|genieacs-sim|"$SIM_BIN")
      shift
      exec "$SIM_BIN" "$@"
      ;;
    -*)
      # Direct genieacs-sim flags. Inject ACS_URL only when -u/--acs-url is omitted.
      has_url=0
      for arg in "$@"; do
        case "$arg" in
          -u|--acs-url|--acs-url=*)
            has_url=1
            break
            ;;
        esac
      done
      if [ "$has_url" -eq 0 ]; then
        acs_url="${ACS_URL:-http://genieacs:7547/}"
        validate_acs_url "$acs_url"
        exec "$SIM_BIN" -u "$acs_url" "$@"
      fi
      exec "$SIM_BIN" "$@"
      ;;
    *)
      exec "$@"
      ;;
  esac
fi

acs_url="${ACS_URL:-http://genieacs:7547/}"
processes="${SIM_PROCESSES:-1}"
wait_ms="${SIM_WAIT:-1000}"
serial="${SIM_SERIAL:-0}"
raw_model="${SIM_DATA_MODEL:-tr098}"

validate_acs_url "$acs_url"

if ! is_non_negative_int "$processes" || [ "$processes" -lt 1 ]; then
  die "SIM_PROCESSES must be a positive integer >= 1 (got: '${processes}')"
fi

if ! is_non_negative_int "$wait_ms"; then
  die "SIM_WAIT must be a non-negative integer in milliseconds (got: '${wait_ms}')"
fi

if ! is_non_negative_int "$serial"; then
  die "SIM_SERIAL must be a non-negative integer (got: '${serial}')"
fi

if [ $((serial + processes)) -gt 1000000 ]; then
  die "SIM_SERIAL (${serial}) + SIM_PROCESSES (${processes}) exceeds 1000000; serial numbers wrap after 6 digits"
fi

model_path="$(resolve_data_model "$raw_model")"
if [ ! -f "$model_path" ] || [ ! -r "$model_path" ]; then
  die "SIM_DATA_MODEL file not found or not readable: '${model_path}' (use 'tr098', 'tr181', or a mounted file path)"
fi

exec "$SIM_BIN" \
  -u "$acs_url" \
  -p "$processes" \
  -w "$wait_ms" \
  -s "$serial" \
  -m "$model_path"
