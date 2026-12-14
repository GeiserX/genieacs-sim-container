#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:-genieacs-sim-container:test}"
NET_NAME="genieacs-sim-test-net-$$"
ACS_NAME="genieacs-sim-mock-acs-$$"

cleanup() {
  docker rm -f "${ACS_NAME}" >/dev/null 2>&1 || true
  docker ps -aq --filter "label=genieacs-sim-test=$$" | xargs -r docker rm -f >/dev/null 2>&1 || true
  docker network rm "${NET_NAME}" >/dev/null 2>&1 || true
}
trap cleanup EXIT

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

pass() {
  printf 'PASS: %s\n' "$1"
}

assert_fails_with() {
  local label="$1"
  local expected="$2"
  shift 2
  local output
  if output=$(docker run --rm "$@" 2>&1); then
    fail "${label}: expected non-zero exit, got 0 (output: ${output})"
  fi
  if ! printf '%s' "${output}" | grep -qF "${expected}"; then
    fail "${label}: expected output to contain '${expected}', got: ${output}"
  fi
  pass "${label}"
}

echo "=== 1. Security & runtime hygiene ==="
uid="$(docker run --rm "${IMAGE}" id -u)"
uname="$(docker run --rm "${IMAGE}" id -un)"
[ "${uid}" != "0" ] || fail "Container runs as root (uid=0)"
[ "${uname}" = "node" ] || fail "Expected user 'node', got '${uname}'"
pass "Runs as non-root user (${uname}, uid=${uid})"

if docker run --rm "${IMAGE}" sh -c 'command -v git >/dev/null 2>&1'; then
  fail "git should not be installed in runtime image"
fi
pass "git is absent from runtime image"

echo "=== 2. Help, version, and legacy CLI passthrough ==="
help_out="$(docker run --rm "${IMAGE}" --help)"
printf '%s' "${help_out}" | grep -qF "ACS_URL" || fail "--help missing ACS_URL"
printf '%s' "${help_out}" | grep -qF "tr181" || fail "--help missing tr181"
pass "--help prints usage, env vars, and built-in models"

ver_out="$(docker run --rm "${IMAGE}" --version)"
[ -n "${ver_out}" ] || fail "--version returned empty output"
pass "--version prints ${ver_out}"

legacy_help="$(docker run --rm "${IMAGE}" ./genieacs-sim --help)"
printf '%s' "${legacy_help}" | grep -qF -- "--acs-url" || fail "legacy ./genieacs-sim --help failed"
pass "Legacy './genieacs-sim --help' passthrough works"

echo "=== 3. Environment variable validation ==="
assert_fails_with "Invalid ACS_URL scheme" "ACS_URL must start with http:// or https://" \
  -e ACS_URL="ftp://genieacs:7547/" "${IMAGE}"
assert_fails_with "Empty ACS_URL host" "ACS_URL must start with http:// or https://" \
  -e ACS_URL="http://" "${IMAGE}"
assert_fails_with "SIM_PROCESSES=0" "SIM_PROCESSES must be a positive integer" \
  -e SIM_PROCESSES="0" "${IMAGE}"
assert_fails_with "SIM_PROCESSES non-numeric" "SIM_PROCESSES must be a positive integer" \
  -e SIM_PROCESSES="abc" "${IMAGE}"
assert_fails_with "SIM_WAIT negative" "SIM_WAIT must be a non-negative integer" \
  -e SIM_WAIT="-5" "${IMAGE}"
assert_fails_with "SIM_SERIAL overflow" "exceeds 1000000" \
  -e SIM_SERIAL="1000000" -e SIM_PROCESSES="1" "${IMAGE}"
assert_fails_with "Missing SIM_DATA_MODEL file" "SIM_DATA_MODEL file not found" \
  -e SIM_DATA_MODEL="/nonexistent/model.csv" "${IMAGE}"

echo "=== 4. Real TR-069 CWMP Inform verification ==="
docker network create "${NET_NAME}" >/dev/null

# Start a minimal mock CWMP ACS using Node inside the same image (no extra image pull or bind mount needed).
# shellcheck disable=SC2016
MOCK_ACS_JS='
const http = require("http");
const server = http.createServer((req, res) => {
  let body = "";
  req.on("data", (chunk) => { body += chunk; });
  req.on("end", () => {
    if (body.includes(":Inform") || body.includes("<Inform")) {
      const serial = (body.match(/<SerialNumber>([^<]+)<\/SerialNumber>/) || [])[1] || "unknown";
      const product = (body.match(/<ProductClass>([^<]+)<\/ProductClass>/) || [])[1] || "unknown";
      const hasTR181 = body.includes("<Name>Device.DeviceInfo.");
      const hasTR098 = body.includes("<Name>InternetGatewayDevice.DeviceInfo.");
      const id = (body.match(/<cwmp:ID[^>]*>([^<]+)<\/cwmp:ID>/) || [])[1] || "1";
      console.log(`INFORM serial=${serial} product=${product} tr098=${hasTR098} tr181=${hasTR181}`);
      const resp = `<?xml version="1.0" encoding="UTF-8"?>` +
        `<soap-env:Envelope xmlns:soap-env="http://schemas.xmlsoap.org/soap/envelope/" xmlns:cwmp="urn:dslforum-org:cwmp-1-0">` +
        `<soap-env:Header><cwmp:ID soap-env:mustUnderstand="1">${id}</cwmp:ID></soap-env:Header>` +
        `<soap-env:Body><cwmp:InformResponse><MaxEnvelopes>1</MaxEnvelopes></cwmp:InformResponse></soap-env:Body>` +
        `</soap-env:Envelope>`;
      res.writeHead(200, { "Content-Type": "text/xml; charset=utf-8", "Content-Length": Buffer.byteLength(resp) });
      res.end(resp);
    } else {
      res.writeHead(204);
      res.end();
    }
  });
});
server.listen(7547, "0.0.0.0", () => console.log("MOCK_ACS_READY"));
'

docker run -d --name "${ACS_NAME}" --network "${NET_NAME}" \
  "${IMAGE}" node -e "${MOCK_ACS_JS}" >/dev/null

# Wait for mock ACS readiness
for _ in $(seq 1 20); do
  if docker logs "${ACS_NAME}" 2>&1 | grep -q "MOCK_ACS_READY"; then
    break
  fi
  sleep 0.25
done
docker logs "${ACS_NAME}" 2>&1 | grep -q "MOCK_ACS_READY" || fail "Mock ACS did not start"

wait_for_inform() {
  local pattern="$1"
  local label="$2"
  for _ in $(seq 1 40); do
    if docker logs "${ACS_NAME}" 2>&1 | grep -qF "${pattern}"; then
      pass "${label}"
      return 0
    fi
    sleep 0.25
  done
  docker logs "${ACS_NAME}" 2>&1 >&2 || true
  fail "${label}: did not observe '${pattern}' in mock ACS logs"
}

# 4a. Default TR-098 via env vars (2 devices, serial offset 42)
cid_tr098="$(docker run -d --label "genieacs-sim-test=$$" --network "${NET_NAME}" \
  -e ACS_URL="http://${ACS_NAME}:7547/" \
  -e SIM_PROCESSES=2 \
  -e SIM_WAIT=100 \
  -e SIM_SERIAL=42 \
  "${IMAGE}")"
wait_for_inform "INFORM serial=000042 product=BM632w tr098=true tr181=false" "TR-098 device 000042 sent CWMP Inform"
wait_for_inform "INFORM serial=000043 product=BM632w tr098=true tr181=false" "TR-098 device 000043 sent CWMP Inform"

# 4b. Verify SIGTERM clean shutdown speed (tini)
start_ts="$(date +%s)"
docker stop -t 5 "${cid_tr098}" >/dev/null
end_ts="$(date +%s)"
elapsed=$((end_ts - start_ts))
[ "${elapsed}" -le 3 ] || fail "Container took ${elapsed}s to stop on SIGTERM (expected <= 3s)"
pass "SIGTERM clean shutdown completed in ${elapsed}s"
docker rm -f "${cid_tr098}" >/dev/null

# 4c. Built-in TR-181 model via env vars
cid_tr181="$(docker run -d --label "genieacs-sim-test=$$" --network "${NET_NAME}" \
  -e ACS_URL="http://${ACS_NAME}:7547/" \
  -e SIM_PROCESSES=1 \
  -e SIM_SERIAL=700 \
  -e SIM_DATA_MODEL=tr181 \
  "${IMAGE}")"
wait_for_inform "INFORM serial=000700 product=TR181-GW tr098=false tr181=true" "TR-181 device 000700 sent CWMP Inform"
docker rm -f "${cid_tr181}" >/dev/null

# 4d. Direct CLI flag passthrough
cid_cli="$(docker run -d --label "genieacs-sim-test=$$" --network "${NET_NAME}" \
  "${IMAGE}" -u "http://${ACS_NAME}:7547/" -p 1 -s 99)"
wait_for_inform "INFORM serial=000099 product=BM632w tr098=true tr181=false" "Direct CLI flag passthrough (-u -p -s) sent CWMP Inform"
docker rm -f "${cid_cli}" >/dev/null

# 4e. Legacy ./genieacs-sim command passthrough
cid_legacy="$(docker run -d --label "genieacs-sim-test=$$" --network "${NET_NAME}" \
  "${IMAGE}" ./genieacs-sim -u "http://${ACS_NAME}:7547/" -p 1 -s 88)"
wait_for_inform "INFORM serial=000088 product=BM632w tr098=true tr181=false" "Legacy ./genieacs-sim command passthrough sent CWMP Inform"
docker rm -f "${cid_legacy}" >/dev/null

echo "ALL TESTS PASSED"
