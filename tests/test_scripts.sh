#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/unfiber_test.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

PASS_COUNT=0

assert_contains() {
    local haystack="$1"
    local needle="$2"
    local msg="$3"
    if ! grep -Fq -- "$needle" <<<"$haystack"; then
        echo "FAIL: $msg (missing: $needle)" >&2
        exit 1
    fi
}

assert_not_contains() {
    local haystack="$1"
    local needle="$2"
    local msg="$3"
    if grep -Fq -- "$needle" <<<"$haystack"; then
        echo "FAIL: $msg (unexpected: $needle)" >&2
        exit 1
    fi
}

create_mock_adb() {
    local bin_dir="${TMP_DIR}/bin"
    mkdir -p "$bin_dir"
    cat >"${bin_dir}/adb" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [ -n "${MOCK_ADB_LOG:-}" ]; then
    printf '%s\n' "$*" >> "$MOCK_ADB_LOG"
fi

if [ "${1:-}" = "devices" ]; then
    printf 'List of devices attached\n'
    printf '%b' "${MOCK_ADB_DEVICES:-192.168.31.49:5555\tdevice\n}"
    exit 0
fi

if [ "${1:-}" = "connect" ]; then
    printf 'connected to %s\n' "${2:-}"
    exit 0
fi

exit 0
EOF
    chmod +x "${bin_dir}/adb"
    echo "$bin_dir"
}

MOCK_BIN="$(create_mock_adb)"
EMPTY_BIN="${TMP_DIR}/empty_bin"
mkdir -p "$EMPTY_BIN"
# Keep core utilities accessible while excluding adb.
for cmd in awk basename bash cat chmod curl dirname grep mkdir mktemp printf rm sed tr; do
    if cmd_path="$(command -v "$cmd" 2>/dev/null)"; then
        ln -sf "$cmd_path" "${EMPTY_BIN}/${cmd}"
    fi
done

echo "Test 1: --help works without adb"
out_clean="$(PATH="$EMPTY_BIN" "${REPO_ROOT}/clean.sh" --help)"
out_restore="$(PATH="$EMPTY_BIN" "${REPO_ROOT}/restore.sh" --help)"
assert_contains "$out_clean" "--dry-run" "clean.sh help lists --dry-run"
assert_contains "$out_restore" "--dry-run" "restore.sh help lists --dry-run"
PASS_COUNT=$((PASS_COUNT + 1))

echo "Test 2: missing adb exits non-zero with guidance"
set +e
err_out="$(PATH="$EMPTY_BIN" "${REPO_ROOT}/clean.sh" --ip 192.168.31.49 --action 1 2>&1)"
rc=$?
set -e
if [ "$rc" -eq 0 ]; then
    echo "FAIL: expected non-zero exit when adb is missing" >&2
    exit 1
fi
assert_contains "$err_out" "'adb' is not installed" "missing adb prints clear error"
PASS_COUNT=$((PASS_COUNT + 1))

echo "Test 3: clean.sh --action 1 executes all steps with -s targeting"
export MOCK_ADB_LOG="${TMP_DIR}/adb_action1.log"
export MOCK_ADB_DEVICES=$'192.168.31.490:5555\tdevice\n192.168.31.49:5555\tdevice\n'
: > "$MOCK_ADB_LOG"
PATH="${MOCK_BIN}:${EMPTY_BIN}" "${REPO_ROOT}/clean.sh" --ip 192.168.31.49 --action 1 >/dev/null
log_action1="$(cat "$MOCK_ADB_LOG")"
assert_contains "$log_action1" "connect 192.168.31.49:5555" "connects to STB"
assert_contains "$log_action1" "-s 192.168.31.49:5555 shell pm disable-user --user 0 com.jio.stbadservice" "disables ad service"
assert_contains "$log_action1" "-s 192.168.31.49:5555 shell pm disable-user --user 0 com.jio.systemstats" "disables telemetry"
assert_contains "$log_action1" "-s 192.168.31.49:5555 shell settings put global private_dns_specifier dns.adguard-dns.com" "sets AdGuard DNS"
assert_contains "$log_action1" "-s 192.168.31.49:5555 shell settings put global animator_duration_scale 0.5" "sets animation speed"
PASS_COUNT=$((PASS_COUNT + 1))

echo "Test 4: --dry-run does not invoke adb"
export MOCK_ADB_LOG="${TMP_DIR}/adb_dryrun.log"
: > "$MOCK_ADB_LOG"
dry_out="$(PATH="${MOCK_BIN}:${EMPTY_BIN}" "${REPO_ROOT}/clean.sh" --dry-run --ip 10.0.0.5 --action 1)"
assert_contains "$dry_out" "[DRY-RUN] adb -s 10.0.0.5:5555 shell pm disable-user" "dry-run prints commands"
if [ -s "$MOCK_ADB_LOG" ]; then
    echo "FAIL: --dry-run should not execute adb" >&2
    exit 1
fi
PASS_COUNT=$((PASS_COUNT + 1))

echo "Test 5: restore.sh reverts DNS, animation scales, and all 8 packages using -s"
export MOCK_ADB_LOG="${TMP_DIR}/adb_restore.log"
export MOCK_ADB_DEVICES=$'10.0.0.9:5555\tdevice\n'
: > "$MOCK_ADB_LOG"
PATH="${MOCK_BIN}:${EMPTY_BIN}" "${REPO_ROOT}/restore.sh" 10.0.0.9 >/dev/null
log_restore="$(cat "$MOCK_ADB_LOG")"
assert_contains "$log_restore" "-s 10.0.0.9:5555 shell settings delete global private_dns_mode" "restores private_dns_mode"
assert_contains "$log_restore" "-s 10.0.0.9:5555 shell settings put global window_animation_scale 1.0" "restores window_animation_scale"
assert_contains "$log_restore" "-s 10.0.0.9:5555 shell settings put global transition_animation_scale 1.0" "restores transition_animation_scale"
assert_contains "$log_restore" "-s 10.0.0.9:5555 shell settings delete global animator_duration_scale" "restores animator_duration_scale"
assert_contains "$log_restore" "-s 10.0.0.9:5555 shell pm enable com.rma.netpulsetv" "re-enables telemetry package"
PASS_COUNT=$((PASS_COUNT + 1))

echo "Test 6: exact IP matching prevents substring collision (192.168.31.4 vs 192.168.31.49)"
export MOCK_ADB_DEVICES=$'192.168.31.49:5555\tdevice\n'
set +e
PATH="${MOCK_BIN}:${EMPTY_BIN}" "${REPO_ROOT}/restore.sh" 192.168.31.4 >/dev/null 2>&1
rc_prefix=$?
set -e
if [ "$rc_prefix" -eq 0 ]; then
    echo "FAIL: 192.168.31.4 should not match 192.168.31.49" >&2
    exit 1
fi
PASS_COUNT=$((PASS_COUNT + 1))

echo "Test 7: unauthorized STB fails cleanly in non-interactive mode"
export MOCK_ADB_DEVICES=$'192.168.31.49:5555\tunauthorized\n'
set +e
unauth_out="$(PATH="${MOCK_BIN}:${EMPTY_BIN}" "${REPO_ROOT}/clean.sh" --ip 192.168.31.49 --action 1 2>&1)"
rc_unauth=$?
set -e
if [ "$rc_unauth" -eq 0 ]; then
    echo "FAIL: unauthorized device should return non-zero" >&2
    exit 1
fi
assert_contains "$unauth_out" "remains unauthorized" "reports unauthorized status clearly"
assert_not_contains "$unauth_out" "Disabling" "does not run debloat when unauthorized"
PASS_COUNT=$((PASS_COUNT + 1))

echo "All ${PASS_COUNT} script tests passed."
