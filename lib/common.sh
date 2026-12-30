#!/usr/bin/env bash
# Shared constants and helpers for Project Unfiber scripts.
# shellcheck disable=SC2034

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

DEFAULT_IP="${DEFAULT_IP:-192.168.31.49}"
PORT="${PORT:-5555}"
DRY_RUN="${DRY_RUN:-0}"
TARGET="${TARGET:-}"
MAX_AUTH_RETRIES="${MAX_AUTH_RETRIES:-3}"

AD_PACKAGES=(
    "com.jio.stbadservice"
    "com.jio.bioscopecontentservice"
    "com.jio.screensaver"
    "com.jio.stbwidget"
)

TELEMETRY_PACKAGES=(
    "com.jio.systemstats"
    "com.rjil.podlogservice"
    "com.inn.nvengineer"
    "com.rma.netpulsetv"
)

ALL_DEBLOAT_PACKAGES=("${AD_PACKAGES[@]}" "${TELEMETRY_PACKAGES[@]}")

check_adb() {
    if ! command -v adb >/dev/null 2>&1; then
        echo -e "${RED}[ERROR] 'adb' is not installed or not in your PATH.${NC}" >&2
        echo -e "On macOS: brew install --cask android-platform-tools" >&2
        echo -e "On Linux: sudo apt install adb" >&2
        echo -e "On Windows: winget install Google.PlatformTools" >&2
        return 1
    fi
}

run_adb() {
    if [ "${DRY_RUN}" = "1" ]; then
        printf '[DRY-RUN] adb'
        printf ' %q' "$@"
        printf '\n'
        return 0
    fi
    adb "$@"
}

run_adb_quiet() {
    if [ "${DRY_RUN}" = "1" ]; then
        run_adb "$@"
        return 0
    fi
    adb "$@" >/dev/null 2>&1
}

adb_device_status() {
    local target="$1"
    adb devices | awk -v target="$target" '$1 == target { print $2; exit }'
}

connect_target() {
    local ip="$1"
    local port="$2"
    local interactive="${3:-1}"
    local attempts=0
    local status

    TARGET="${ip}:${port}"

    if [ "${DRY_RUN}" = "1" ]; then
        run_adb connect "$TARGET"
        return 0
    fi

    while true; do
        echo -e "${CYAN}[*] Connecting to ${TARGET}...${NC}"
        adb connect "$TARGET" >/dev/null

        status="$(adb_device_status "$TARGET")"
        if [ "$status" = "device" ]; then
            echo -e "${GREEN}[✓] Successfully connected and authorized on ${TARGET}!${NC}"
            return 0
        elif [ "$status" = "unauthorized" ]; then
            attempts=$((attempts + 1))
            if [ "$interactive" != "1" ] || [ "$attempts" -ge "$MAX_AUTH_RETRIES" ]; then
                echo -e "${RED}[ERROR] Device ${TARGET} remains unauthorized after ${attempts} attempt(s).${NC}" >&2
                return 1
            fi
            echo -e "${YELLOW}[!] Device connected but UNAUTHORIZED.${NC}"
            echo -e "Please look at your TV screen and select 'Allow USB Debugging' with your remote."
            read -rp "Press Enter once allowed..."
        else
            echo -e "${RED}[ERROR] Connection failed or port ${port} refused on ${TARGET}.${NC}" >&2
            echo -e "Ensure the STB is powered on and connected to the same Wi-Fi network." >&2
            return 1
        fi
    done
}

restore_device_defaults() {
    echo "1. Reverting Private DNS to default (DHCP)..."
    run_adb -s "$TARGET" shell settings delete global private_dns_mode || true
    run_adb -s "$TARGET" shell settings delete global private_dns_specifier || true

    echo "2. Reverting animation scales to 1.0x..."
    run_adb -s "$TARGET" shell settings put global window_animation_scale 1.0
    run_adb -s "$TARGET" shell settings put global transition_animation_scale 1.0
    run_adb -s "$TARGET" shell settings delete global animator_duration_scale || \
        run_adb -s "$TARGET" shell settings put global animator_duration_scale 1.0

    echo "3. Re-enabling all debloated system packages..."
    local pkg
    for pkg in "${ALL_DEBLOAT_PACKAGES[@]}"; do
        echo -n "Enabling ${pkg}... "
        if run_adb_quiet -s "$TARGET" shell pm enable "$pkg"; then
            echo -e "${GREEN}Done${NC}"
        else
            echo -e "${YELLOW}Skipped${NC}"
        fi
    done
}
