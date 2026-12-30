#!/usr/bin/env bash
# ==============================================================================
# Jio AirFiber Set-Top Box (JMSC200A) Optimization & Debloat Toolkit
# Safe, non-root, fully reversible optimization for JioOS 2.0 / Android TV 11
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

CLI_IP=""
CLI_ACTION=""
AUTO_YES=0

usage() {
    cat <<'EOF'
Usage: ./clean.sh [OPTIONS]

Safe, non-root debloat and optimization toolkit for Jio AirFiber STB (JMSC200A).

Options:
  -i, --ip <IP>        Jio STB IP address (default: 192.168.31.49 or prompt)
  -p, --port <PORT>    ADB TCP port (default: 5555)
  -a, --action <1-7>   Run a single menu action non-interactively and exit
  -n, --dry-run        Print adb/curl commands without executing them
  -y, --yes            Auto-confirm restore action without prompting
  -h, --help           Show this help message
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
            -a|--action)
                [ "$#" -ge 2 ] || { echo -e "${RED}[ERROR] Missing value for $1${NC}" >&2; exit 2; }
                CLI_ACTION="$2"
                shift 2
                ;;
            -n|--dry-run)
                DRY_RUN=1
                shift
                ;;
            -y|--yes)
                AUTO_YES=1
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                echo -e "${RED}[ERROR] Unknown argument: $1${NC}" >&2
                usage >&2
                exit 2
                ;;
        esac
    done
}

connect_stb() {
    local stb_ip="${CLI_IP:-${STB_IP:-}}"
    local interactive=0
    if [ -z "$stb_ip" ]; then
        read -rp "Enter Jio STB IP Address [${DEFAULT_IP}]: " stb_ip
        stb_ip="${stb_ip:-$DEFAULT_IP}"
        interactive=1
    fi
    connect_target "$stb_ip" "$PORT" "$interactive"
}

disable_packages() {
    local pkg
    for pkg in "$@"; do
        echo -n "Disabling ${pkg}... "
        if run_adb_quiet -s "$TARGET" shell pm disable-user --user 0 "$pkg"; then
            echo -e "${GREEN}Done${NC}"
        else
            echo -e "${YELLOW}Skipped/Already disabled${NC}"
        fi
    done
}

debloat_ads() {
    echo -e "\n${BLUE}=== Step 1: Disabling Home-Screen Ad & Recommendation Services ===${NC}"
    disable_packages "${AD_PACKAGES[@]}"
}

debloat_telemetry() {
    echo -e "\n${BLUE}=== Step 2: Disabling Background Telemetry & Logging Probes ===${NC}"
    disable_packages "${TELEMETRY_PACKAGES[@]}"
}

enable_adguard_dns() {
    echo -e "\n${BLUE}=== Step 3: Enabling AdGuard Private DNS (DoT) ===${NC}"
    echo -e "${CYAN}This blocks ad-trackers and suppresses on-demand JioHotstar ads.${NC}"
    run_adb -s "$TARGET" shell settings put global private_dns_specifier dns.adguard-dns.com
    run_adb -s "$TARGET" shell settings put global private_dns_mode hostname
    echo -e "${GREEN}[✓] Private DNS configured to dns.adguard-dns.com over TLS (port 853).${NC}"
}

apply_speed_tweak() {
    echo -e "\n${BLUE}=== Step 4: Applying Animation Speed Tweak (2x Snappier UI) ===${NC}"
    run_adb -s "$TARGET" shell settings put global window_animation_scale 0.5
    run_adb -s "$TARGET" shell settings put global transition_animation_scale 0.5
    run_adb -s "$TARGET" shell settings put global animator_duration_scale 0.5
    echo -e "${GREEN}[✓] Animation scales set to 0.5x.${NC}"
}

download_and_install_apk() {
    local label="$1"
    local filename="$2"
    local url="$3"
    local dl_dir="$4"
    local dest="${dl_dir}/${filename}"

    echo -e "${CYAN}Downloading ${label}...${NC}"
    if [ "${DRY_RUN}" = "1" ]; then
        printf '[DRY-RUN] curl -fsSL -o %q %q\n' "$dest" "$url"
    else
        curl -fsSL -o "$dest" "$url"
    fi
    run_adb -s "$TARGET" install -r "$dest"
    echo -e "${GREEN}[✓] ${label} installed successfully!${NC}"
}

install_apps() {
    echo -e "\n${BLUE}=== Step 5: Curated Android TV Apps Installer ===${NC}"
    echo "1) Stremio Android TV (Official 32-bit Leanback)"
    echo "2) SmartTube (Ad-free YouTube with SponsorBlock)"
    echo "3) Projectivy Launcher (Clean, ad-free Apple TV-style launcher)"
    echo "4) Alder (Stremio custom Android TV client)"
    echo "5) Nuvio TV (Media library client)"
    echo "6) BitChord TV (Hi-res audio player with Apple Music UI)"
    echo "7) Install All of the Above"
    echo "0) Skip App Installation"
    local app_choice
    read -rp "Select an option [0-7]: " app_choice

    local dl_dir
    dl_dir="$(mktemp -d "${TMPDIR:-/tmp}/jiostb_downloads.XXXXXX")"
    install_by_id() {
        case "$1" in
            1)
                download_and_install_apk "Stremio Android TV (armeabi-v7a)" "stremio.apk" \
                    "https://dl.strem.io/android/v1.10.4-androidTV/com.stremio.one-1.10.4-31048580-armeabi-v7a.apk" "$dl_dir"
                ;;
            2)
                download_and_install_apk "SmartTube Stable (armeabi-v7a)" "smarttube.apk" \
                    "https://github.com/yuliskov/SmartTube/releases/download/32.68s/SmartTube_stable_32.68_armeabi-v7a.apk" "$dl_dir"
                ;;
            3)
                download_and_install_apk "Projectivy Launcher" "projectivy.apk" \
                    "https://github.com/spocky/miproja1/releases/download/4.72/ProjectivyLauncher-4.72-c97-xda-release.apk" "$dl_dir"
                ;;
            4)
                download_and_install_apk "Alder v1.1.0" "alder.apk" \
                    "https://github.com/aradhyas8/Alder/releases/download/v1.1.0/Alder.apk" "$dl_dir"
                ;;
            5)
                download_and_install_apk "Nuvio TV (armeabi-v7a)" "nuvio.apk" \
                    "https://github.com/NuvioMedia/NuvioTV/releases/download/1.0.0/app-full-armeabi-v7a-release.apk" "$dl_dir"
                ;;
            6)
                download_and_install_apk "BitChord TV (armeabi-v7a)" "bitchord.apk" \
                    "https://github.com/kushagrasinghx/BitChord/releases/download/v1.8.1/BitChordTV-v1.8.1_armeabi-v7a.apk" "$dl_dir"
                ;;
        esac
    }

    (
        trap 'rm -rf "$dl_dir"' EXIT
        case "$app_choice" in
            1|2|3|4|5|6)
                install_by_id "$app_choice"
                ;;
            7)
                local id
                for id in 1 2 3 4 5 6; do
                    install_by_id "$id"
                done
                ;;
            *)
                echo "Skipping app installation."
                ;;
        esac
    )
}

restore_all() {
    echo -e "\n${YELLOW}=== Full Factory Configuration Restore ===${NC}"
    local confirm="n"
    if [ "${AUTO_YES}" = "1" ]; then
        confirm="y"
    else
        read -rp "Are you sure you want to revert all changes? [y/N]: " confirm
    fi

    if [[ "$confirm" =~ ^[Yy]$ ]]; then
        restore_device_defaults
        echo -e "${GREEN}[✓] Complete restore finished. STB is back to factory behavior.${NC}"
    else
        echo "Restore cancelled."
    fi
}

run_action() {
    local option="$1"
    case "$option" in
        1)
            debloat_ads
            debloat_telemetry
            enable_adguard_dns
            apply_speed_tweak
            echo -e "\n${GREEN}[✓] Full Recommended Setup Complete!${NC}"
            ;;
        2) debloat_ads ;;
        3) debloat_telemetry ;;
        4) enable_adguard_dns ;;
        5) apply_speed_tweak ;;
        6) install_apps ;;
        7) restore_all ;;
        0) exit 0 ;;
        *)
            echo -e "${RED}Invalid option: ${option}${NC}" >&2
            return 1
            ;;
    esac
}

main_menu() {
    if [ -t 1 ]; then
        clear || true
    fi
    echo -e "${CYAN}================================================================${NC}"
    echo -e "${CYAN}     Jio AirFiber STB (JMSC200A) Optimization & Debloat Tool     ${NC}"
    echo -e "${CYAN}================================================================${NC}"
    echo "1) Full Recommended Setup (Ads + Telemetry + AdGuard DNS + Speed)"
    echo "2) Disable Home-Screen Ads Only"
    echo "3) Disable Telemetry / Background Probes Only"
    echo "4) Enable AdGuard Private DNS (Hotstar Ad Reduction)"
    echo "5) Apply 2x Speed Animation Tweak"
    echo "6) Install Curated TV Apps (Stremio, SmartTube, Projectivy, etc.)"
    echo "7) Restore Everything to Factory Defaults"
    echo "0) Exit"
    echo -e "${CYAN}----------------------------------------------------------------${NC}"
    local option
    read -rp "Select an option [0-7]: " option
    run_action "$option"
}

main() {
    parse_args "$@"
    if [ "${DRY_RUN}" != "1" ]; then
        check_adb
    fi
    connect_stb

    if [ -n "$CLI_ACTION" ]; then
        run_action "$CLI_ACTION"
        return 0
    fi

    while true; do
        main_menu
        read -rp "Press Enter to return to main menu or Ctrl+C to exit..."
    done
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
