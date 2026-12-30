#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

CLI_IP=""

usage() {
    cat <<'EOF'
Usage: ./restore.sh [OPTIONS] [STB_IP]

Revert Private DNS, animation scales, and disabled system packages on a Jio STB.

Options:
  -i, --ip <IP>      Jio STB IP address (default: 192.168.31.49)
  -p, --port <PORT>  ADB TCP port (default: 5555)
  -n, --dry-run      Print adb commands without executing them
  -h, --help         Show this help message
EOF
}

parse_args() {
    while [ "$#" -gt 0 ]; do
        case "$1" in
            -i|--ip)
                [ "$#" -ge 2 ] || { echo -e "${RED}[ERROR] Missing value for $1${NC}" >&2; exit 2; }
                CLI_IP="$2"
                shift 2
                ;;
            -p|--port)
                [ "$#" -ge 2 ] || { echo -e "${RED}[ERROR] Missing value for $1${NC}" >&2; exit 2; }
                PORT="$2"
                shift 2
                ;;
            -n|--dry-run)
                DRY_RUN=1
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            -*)
                echo -e "${RED}[ERROR] Unknown argument: $1${NC}" >&2
                usage >&2
                exit 2
                ;;
            *)
                if [ -n "$CLI_IP" ]; then
                    echo -e "${RED}[ERROR] Unexpected argument: $1${NC}" >&2
                    usage >&2
                    exit 2
                fi
                CLI_IP="$1"
                shift
                ;;
        esac
    done
}

main() {
    parse_args "$@"
    local stb_ip="${CLI_IP:-${STB_IP:-$DEFAULT_IP}}"

    echo "=== Jio STB Full Emergency Restore Script ==="
    if [ "${DRY_RUN}" != "1" ]; then
        check_adb
    fi
    connect_target "$stb_ip" "$PORT" 0
    restore_device_defaults

    echo ""
    echo "Note: Sideloaded apps (Stremio, Alder, Nuvio, BitChord) can be removed anytime with:"
    echo "  adb -s ${TARGET} uninstall com.stremio.one"
    echo "  adb -s ${TARGET} uninstall dev.alder"
    echo "  adb -s ${TARGET} uninstall com.nuvio.tv"
    echo "  adb -s ${TARGET} uninstall com.music.bitchord.tv"
    echo ""
    echo "=== Restored to factory configuration ==="
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
