#!/usr/bin/env bash
# ==============================================================================
# Jio AirFiber Set-Top Box (JMSC200A) Optimization & Debloat Toolkit
# Safe, non-root, fully reversible optimization for JioOS 2.0 / Android TV 11
# ==============================================================================

set -eo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Default values
DEFAULT_IP="192.168.31.49"
PORT="5555"

check_adb() {
    if ! command -v adb &> /dev/null; then
        echo -e "${RED}[ERROR] 'adb' is not installed or not in your PATH.${NC}"
        echo -e "On macOS: brew install --cask android-platform-tools"
        echo -e "On Linux: sudo apt install adb"
        echo -e "On Windows: winget install Google.PlatformTools"
        exit 1
    fi
}

connect_stb() {
    read -rp "Enter Jio STB IP Address [$DEFAULT_IP]: " STB_IP
    STB_IP="${STB_IP:-$DEFAULT_IP}"
    TARGET="$STB_IP:$PORT"

    echo -e "${CYAN}[*] Connecting to $TARGET...${NC}"
    adb connect "$TARGET"

    # Verify connection status
    STATUS=$(adb devices | grep "$TARGET" | awk '{print $2}')
    if [ "$STATUS" = "device" ]; then
        echo -e "${GREEN}[✓] Successfully connected and authorized on $TARGET!${NC}"
    elif [ "$STATUS" = "unauthorized" ]; then
        echo -e "${YELLOW}[!] Device connected but UNAUTHORIZED.${NC}"
        echo -e "Please look at your TV screen and select 'Allow USB Debugging' with your remote."
        read -rp "Press Enter once allowed..."
        connect_stb
    else
        echo -e "${RED}[ERROR] Connection failed or port 5555 refused on $TARGET.${NC}"
        echo -e "Ensure the STB is powered on and connected to the same Wi-Fi network."
        exit 1
    fi
}

debloat_ads() {
    echo -e "\n${BLUE}=== Step 1: Disabling Home-Screen Ad & Recommendation Services ===${NC}"
    AD_PACKAGES=(
        "com.jio.stbadservice"
        "com.jio.bioscopecontentservice"
        "com.jio.screensaver"
        "com.jio.stbwidget"
    )
    for pkg in "${AD_PACKAGES[@]}"; do
        echo -n "Disabling $pkg... "
        adb -s "$TARGET" shell pm disable-user --user 0 "$pkg" 2>&1 > /dev/null && echo -e "${GREEN}Done${NC}" || echo -e "${YELLOW}Skipped/Already disabled${NC}"
    done
}

debloat_telemetry() {
    echo -e "\n${BLUE}=== Step 2: Disabling Background Telemetry & Logging Probes ===${NC}"
    TELEMETRY_PACKAGES=(
        "com.jio.systemstats"
        "com.rjil.podlogservice"
        "com.inn.nvengineer"
        "com.rma.netpulsetv"
    )
    for pkg in "${TELEMETRY_PACKAGES[@]}"; do
        echo -n "Disabling $pkg... "
        adb -s "$TARGET" shell pm disable-user --user 0 "$pkg" 2>&1 > /dev/null && echo -e "${GREEN}Done${NC}" || echo -e "${YELLOW}Skipped/Already disabled${NC}"
    done
}

enable_adguard_dns() {
    echo -e "\n${BLUE}=== Step 3: Enabling AdGuard Private DNS (DoT) ===${NC}"
    echo -e "${CYAN}This blocks ad-trackers and suppresses on-demand JioHotstar ads.${NC}"
    adb -s "$TARGET" shell settings put global private_dns_specifier dns.adguard-dns.com
    adb -s "$TARGET" shell settings put global private_dns_mode hostname
    echo -e "${GREEN}[✓] Private DNS configured to dns.adguard-dns.com over TLS (port 853).${NC}"
}

apply_speed_tweak() {
    echo -e "\n${BLUE}=== Step 4: Applying Animation Speed Tweak (2x Snappier UI) ===${NC}"
    adb -s "$TARGET" shell settings put global window_animation_scale 0.5
    adb -s "$TARGET" shell settings put global transition_animation_scale 0.5
    adb -s "$TARGET" shell settings put global animator_duration_scale 0.5
    echo -e "${GREEN}[✓] Animation scales set to 0.5x.${NC}"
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
    read -rp "Select an option [0-7]: " APP_CHOICE

    DL_DIR="/tmp/jiostb_downloads"
    mkdir -p "$DL_DIR"

    install_stremio() {
        echo -e "${CYAN}Downloading Stremio Android TV (armeabi-v7a)...${NC}"
        curl -L -o "$DL_DIR/stremio.apk" "https://dl.strem.io/android/v1.10.4-androidTV/com.stremio.one-1.10.4-31048580-armeabi-v7a.apk"
        adb -s "$TARGET" install -r "$DL_DIR/stremio.apk"
        echo -e "${GREEN}[✓] Stremio installed successfully!${NC}"
    }

    install_smarttube() {
        echo -e "${CYAN}Downloading SmartTube Stable (armeabi-v7a)...${NC}"
        curl -L -o "$DL_DIR/smarttube.apk" "https://github.com/yuliskov/SmartTube/releases/download/32.68s/SmartTube_stable_32.68_armeabi-v7a.apk"
        adb -s "$TARGET" install -r "$DL_DIR/smarttube.apk"
        echo -e "${GREEN}[✓] SmartTube installed successfully!${NC}"
    }

    install_projectivy() {
        echo -e "${CYAN}Downloading Projectivy Launcher...${NC}"
        curl -L -o "$DL_DIR/projectivy.apk" "https://github.com/spocky/miproja1/releases/download/4.72/ProjectivyLauncher-4.72-c97-xda-release.apk"
        adb -s "$TARGET" install -r "$DL_DIR/projectivy.apk"
        echo -e "${GREEN}[✓] Projectivy Launcher installed successfully!${NC}"
    }

    install_alder() {
        echo -e "${CYAN}Downloading Alder v1.1.0...${NC}"
        curl -L -o "$DL_DIR/alder.apk" "https://github.com/aradhyas8/Alder/releases/download/v1.1.0/Alder.apk"
        adb -s "$TARGET" install -r "$DL_DIR/alder.apk"
        echo -e "${GREEN}[✓] Alder installed successfully!${NC}"
    }

    install_nuvio() {
        echo -e "${CYAN}Downloading Nuvio TV (armeabi-v7a)...${NC}"
        curl -L -o "$DL_DIR/nuvio.apk" "https://github.com/NuvioMedia/NuvioTV/releases/download/1.0.0/app-full-armeabi-v7a-release.apk"
        adb -s "$TARGET" install -r "$DL_DIR/nuvio.apk"
        echo -e "${GREEN}[✓] Nuvio TV installed successfully!${NC}"
    }

    install_bitchord() {
        echo -e "${CYAN}Downloading BitChord TV (armeabi-v7a)...${NC}"
        curl -L -o "$DL_DIR/bitchord.apk" "https://github.com/kushagrasinghx/BitChord/releases/download/v1.8.1/BitChordTV-v1.8.1_armeabi-v7a.apk"
        adb -s "$TARGET" install -r "$DL_DIR/bitchord.apk"
        echo -e "${GREEN}[✓] BitChord TV installed successfully!${NC}"
    }

    case "$APP_CHOICE" in
        1) install_stremio ;;
        2) install_smarttube ;;
        3) install_projectivy ;;
        4) install_alder ;;
        5) install_nuvio ;;
        6) install_bitchord ;;
        7)
            install_stremio
            install_smarttube
            install_projectivy
            install_alder
            install_nuvio
            install_bitchord
            ;;
        *) echo "Skipping app installation." ;;
    esac
}

restore_all() {
    echo -e "\n${YELLOW}=== Full Factory Configuration Restore ===${NC}"
    read -rp "Are you sure you want to revert all changes? [y/N]: " CONFIRM
    if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
        echo "Reverting Private DNS..."
        adb -s "$TARGET" shell settings delete global private_dns_mode || true
        adb -s "$TARGET" shell settings delete global private_dns_specifier || true

        echo "Reverting animation scales..."
        adb -s "$TARGET" shell settings put global window_animation_scale 1.0
        adb -s "$TARGET" shell settings put global transition_animation_scale 1.0
        adb -s "$TARGET" shell settings delete global animator_duration_scale || adb -s "$TARGET" shell settings put global animator_duration_scale 1.0

        echo "Re-enabling all debloated packages..."
        ALL_PACKAGES=(
            "com.jio.stbadservice"
            "com.jio.bioscopecontentservice"
            "com.jio.screensaver"
            "com.jio.stbwidget"
            "com.jio.systemstats"
            "com.rjil.podlogservice"
            "com.inn.nvengineer"
            "com.rma.netpulsetv"
        )
        for pkg in "${ALL_PACKAGES[@]}"; do
            echo -n "Enabling $pkg... "
            adb -s "$TARGET" shell pm enable "$pkg" 2>&1 > /dev/null && echo -e "${GREEN}Done${NC}" || echo -e "${YELLOW}Skipped${NC}"
        done
        echo -e "${GREEN}[✓] Complete restore finished. STB is back to factory behavior.${NC}"
    fi
}

main_menu() {
    clear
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
    read -rp "Select an option [0-7]: " OPTION

    case "$OPTION" in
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
        *) echo "Invalid option." ;;
    esac
}

# Main Execution Flow
check_adb
connect_stb
while true; do
    main_menu
    read -rp "Press Enter to return to main menu or Ctrl+C to exit..."
done
