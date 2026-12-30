# Project Unfiber

**Unshackle, debloat, and optimize your Jio AirFiber Set-Top Box (JMSC200A / JioOS 2.0).**

A safe, non-root, fully reversible guide and automated toolkit to clean up the **Reliance Jio AirFiber / JioFiber Set-Top Box**.

Transform your Jio STB with **zero home-screen ads, zero telemetry battery/memory drain, ad-reduced streaming, a 2x faster interface, and native third-party Android TV apps (Stremio, SmartTube, Projectivy Launcher, Alder, Nuvio, BitChord)**.

---

## 🎯 What This Solves

| Problem on Stock Jio STB | Solution Provided by Project Unfiber |
| :--- | :--- |
| **Intrusive Home-Screen Ads** | Disables background ad engines and trailer recommendation pushers. |
| **Idle Screen Ads** | Replaces sponsored idle screensaver takeovers with standard TV sleep. |
| **Hotstar On-Demand Ads** | Routes queries through encrypted AdGuard Private DNS over TLS (DoT). |
| **Sluggish UI & Input Lag** | Optimizes Android animation duration scales to `0.5x` for 2x snappier navigation. |
| **Locked Out of Third-Party Apps** | Identifies correct 32-bit (`armeabi-v7a`) builds and sideloads verified TV apps. |
| **Aggressive Telemetry** | Silences background bandwidth/eMMC wear loggers without breaking updates. |

---

## 🛡️ Safety & Architecture First

Unlike risky bootloader exploits (e.g. TR-069 MITM proxies or hardware pin-shorting which can permanently brick your device), Project Unfiber:
* **Requires NO root access** and **NO bootloader unlocking**.
* Uses standard Android user-level package states (`pm disable-user --user 0`).
* **Protects all critical carrier anchors:**
  * `com.media.jio.sso.stb` (Single Sign-On & active subscription entitlements remain 100% functional).
  * `com.jio.remote.btserver` (Bluetooth voice remote pairing remains untouched).
  * `com.jio.store` & `com.jio.httpupdate` (System OTA updates remain operational).
  * `com.iwedia.ui.rjio.launcher.reliance` (Stock launcher is preserved for safe coexistence).
* Includes a **one-click full restore script** that reverts the box to factory defaults anytime.

---

## 🔬 Tested Hardware & Platform Specifications

| Specification | Details |
| :--- | :--- |
| **Model** | Jio IPSTB `JMSC200A` (Board variants: `JMSC200Av1`, `JMSC200Av2`, `JMSC200A2_J`) |
| **SoC** | **Amlogic S905X4** (Quad-Core ARM Cortex-A55 @ 2.0 GHz) |
| **GPU** | ARM Mali-G31 MP2 (AV1, VP9, H.265 4K@60fps hardware decoding) |
| **RAM / Flash** | 2 GB LPDDR4 / 32 GB eMMC 5.1 |
| **OS / Build** | **JioOS 2.0** (TeleOS on Android TV 11 / API 30, Kernel 5.4.125) |
| **Tested Builds** | `JioSTB-JMSC200A-24.2.43`, `JioSTB-JMSC200A-25.1.9` |
| **CRITICAL ABI NOTE** | **The Android userspace is 32-bit (`armeabi-v7a`)**. 64-bit (`arm64-v8a`) APKs will fail with `INSTALL_FAILED_NO_MATCHING_ABIS`. Always use 32-bit or universal APKs. |

---

## 🚀 Quick Start (Automated Toolkit)

### Prerequisites
1. A computer (Mac, Windows, or Linux) connected to the **same local Wi-Fi / network** as your Jio STB.
2. Android Debug Bridge (`adb`) installed:
   * **macOS:** `brew install --cask android-platform-tools`
   * **Windows:** `winget install Google.PlatformTools` (or download Android Platform-Tools)
   * **Linux:** `sudo apt install adb`

### How to Connect ADB to Your STB
1. Ensure your STB is powered on and note its IP address from **Settings > Network** (or your router DHCP client list, e.g., `192.168.31.49`).
2. Open terminal and run:
   ```bash
   adb connect <STB_IP>:5555
   ```
3. A prompt will appear on your TV: **"Allow USB/Network debugging?"**. Check **"Always allow"** and click **OK** with your remote.
4. Verify connection:
   ```bash
   adb devices
   # Output must show: <STB_IP>:5555 device
   ```

### Running the Interactive Script
```bash
git clone https://github.com/Ayan645/Project-Unfiber.git
cd Project-Unfiber
chmod +x clean.sh restore.sh
./clean.sh
```

Non-interactive & preview options are also supported:
```bash
# Preview the full recommended setup without changing the STB
./clean.sh --dry-run --ip 192.168.31.49 --action 1

# Apply the recommended setup directly to a specific STB IP
./clean.sh --ip 192.168.31.49 --action 1

# Restore a specific STB IP (reverts DNS, animation scales, and disabled packages)
./restore.sh 192.168.31.49
```

---

## 🛠️ Manual Step-by-Step Instructions

If you prefer running commands manually via terminal:

### 1. Disable Home-Screen Ad & Recommendation Services
```bash
# Disable background ad campaign fetcher and interstitials
adb shell pm disable-user --user 0 com.jio.stbadservice

# Disable sponsored trailer and promotional recommendation feed
adb shell pm disable-user --user 0 com.jio.bioscopecontentservice

# Disable sponsored idle screensaver posters
adb shell pm disable-user --user 0 com.jio.screensaver

# Disable promotional header banner widgets
adb shell pm disable-user --user 0 com.jio.stbwidget
```

### 2. Disable Background Telemetry & Logging Probes
```bash
# Disable device usage metrics & app analytics uploader
adb shell pm disable-user --user 0 com.jio.systemstats

# Stop continuous debug log generation to eMMC flash
adb shell pm disable-user --user 0 com.rjil.podlogservice

# Stop NetVelocity background speed/bandwidth monitor
adb shell pm disable-user --user 0 com.inn.nvengineer

# Stop NetPulse carrier latency probe
adb shell pm disable-user --user 0 com.rma.netpulsetv
```

### 3. Enable AdGuard Private DNS (DoT)
Enables encrypted DNS over TLS on port 853 to drop known ad and tracking domains (suppresses on-demand JioHotstar ads):
```bash
adb shell settings put global private_dns_specifier dns.adguard-dns.com
adb shell settings put global private_dns_mode hostname
```

### 4. 2x Faster Navigation (Animation Duration Scaling)
Cuts Android UI transition delays in half, making remote navigation instantaneous on the Mali-G31 GPU:
```bash
adb shell settings put global window_animation_scale 0.5
adb shell settings put global transition_animation_scale 0.5
adb shell settings put global animator_duration_scale 0.5
```

---

## 📺 Recommended Third-Party Android TV Apps

Because the JMSC200A runs a 32-bit userland (`armeabi-v7a`), download these verified compatible builds:

| App | Purpose | Recommended Build & Official Source |
| :--- | :--- | :--- |
| **Stremio** | Native streaming media center | [Official Download](https://www.stremio.com/downloads): Select **Android TV 32-bit ARM** (`armeabi-v7a`) |
| **SmartTube** | 100% ad-free YouTube with SponsorBlock | [yuliskov/SmartTube Releases](https://github.com/yuliskov/SmartTube/releases): Select `SmartTube_stable_..._armeabi-v7a.apk` |
| **Projectivy Launcher** | Minimalist Apple TV-style home screen | [spocky/miproja1 Releases](https://github.com/spocky/miproja1/releases): Select Universal release |
| **Alder** | Modern custom Stremio TV client | [aradhyas8/Alder Releases](https://github.com/aradhyas8/Alder/releases) |
| **Nuvio TV** | Personal media library client | [NuvioMedia/NuvioTV Releases](https://github.com/NuvioMedia/NuvioTV/releases): Select `armeabi-v7a` |
| **BitChord TV** | Hi-Res music player with Apple Music UI | [kushagrasinghx/BitChord Releases](https://github.com/kushagrasinghx/BitChord/releases): Select `BitChordTV-..._armeabi-v7a.apk` |

### Installing via ADB
```bash
adb install -r <path_to_downloaded_apk>
```

---

## 🔄 Emergency Reversal & Factory Rollback

To instantly restore every single setting and package back to factory defaults:

```bash
# 1. Revert Private DNS to DHCP default
adb shell settings delete global private_dns_mode
adb shell settings delete global private_dns_specifier

# 2. Revert animation scales back to 1.0x
adb shell settings put global window_animation_scale 1.0
adb shell settings put global transition_animation_scale 1.0
adb shell settings delete global animator_duration_scale

# 3. Re-enable all debloated packages
adb shell pm enable com.jio.stbadservice
adb shell pm enable com.jio.bioscopecontentservice
adb shell pm enable com.jio.screensaver
adb shell pm enable com.jio.stbwidget
adb shell pm enable com.jio.systemstats
adb shell pm enable com.rjil.podlogservice
adb shell pm enable com.inn.nvengineer
adb shell pm enable com.rma.netpulsetv
```

Or simply run:
```bash
./restore.sh [STB_IP]
# Or preview with:
./restore.sh --dry-run 192.168.31.49
```

---

## 🧪 Testing & CI

Run the offline mock-ADB test suite and syntax checks locally without connecting a physical STB:

```bash
bash -n clean.sh restore.sh lib/common.sh tests/test_scripts.sh
bash tests/test_scripts.sh
```

GitHub Actions CI (`.github/workflows/ci.yml`) runs `bash -n`, `shellcheck -x`, and `bash tests/test_scripts.sh` on every push and pull request.

---

## ⚖️ Disclaimer

* This project is not affiliated with, authorized, or endorsed by Reliance Jio Infocomm Ltd.
* All trademarks belong to their respective owners.
* All steps utilize standard, non-destructive Android Debug Bridge (ADB) commands supported natively by Android TV.
