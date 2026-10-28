#!/usr/bin/env bash
set -e

STB_IP="192.168.31.49"
PORT="5555"

echo "=== Jio STB Full Emergency Restore Script ==="
adb connect "$STB_IP:$PORT"

# 1. Revert Private DNS to DHCP default
echo "1. Reverting Private DNS to default (DHCP)..."
adb shell settings delete global private_dns_mode || true
adb shell settings delete global private_dns_specifier || true

# 2. Re-enable all debloated packages
echo "2. Re-enabling all debloated system packages..."
PACKAGES=(
    "com.jio.stbadservice"
    "com.jio.bioscopecontentservice"
    "com.jio.screensaver"
    "com.jio.stbwidget"
    "com.jio.systemstats"
    "com.rjil.podlogservice"
    "com.inn.nvengineer"
    "com.rma.netpulsetv"
)

for pkg in "${PACKAGES[@]}"; do
    echo "Enabling $pkg..."
    adb shell pm enable "$pkg" || true
done

echo ""
echo "Note: Sideloaded apps (Stremio, Alder, Nuvio, BitChord) can be removed anytime with:"
echo "  adb uninstall com.stremio.one"
echo "  adb uninstall dev.alder"
echo "  adb uninstall com.nuvio.tv"
echo "  adb uninstall com.music.bitchord.tv"
echo ""
echo "=== Restored to factory configuration ==="
