#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Alientek ATK-DLRK3588 (Fedora 45 / Linux 7.4)
# Hardware: Realtek RTL8733BU Wi-Fi (USB 0bda:b733)
# Purpose:  Clone rtl8733bu driver, apply Linux 7.4 compatibility patch,
#           install via DKMS, reduce driver log spam, keep kernel wlan0/wlan1
#           names, and leave virtual wlan1 unmanaged by NetworkManager.
#
# Usage:
#   sudo ./wifi-rtl8733bu.sh [install|status|revert]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_FILE="${SCRIPT_DIR}/../patches/rtl8733bu-linux-7.4.patch"

PKG_NAME="rtl8733bu"
PKG_VER="1.0"
SRC_DIR="/usr/src/${PKG_NAME}-${PKG_VER}"
REPO_URL="https://github.com/Charliechen114514/rtl8733bu-linux-driver.git"

MODULES_LOAD_CONF="/etc/modules-load.d/rtl8733bu.conf"
MODPROBE_CONF="/etc/modprobe.d/rtl8733bu.conf"
LINK_CONF="/etc/systemd/network/80-rtl8733bu.link"
NM_CONF="/etc/NetworkManager/conf.d/99-rtl8733bu-single-if.conf"

ACTION="${1:-install}"

log()  { printf '[wifi-rtl8733bu] %s\n' "$*"; }
warn() { printf '[wifi-rtl8733bu] WARN: %s\n' "$*" >&2; }
die()  { printf '[wifi-rtl8733bu] ERROR: %s\n' "$*" >&2; exit 1; }

require_root() {
    [[ ${EUID:-$(id -u)} -eq 0 ]] || die "Please run as root (use sudo)."
}

usage() {
    cat <<'EOF'
Usage:
  sudo ./wifi-rtl8733bu.sh [install|status|revert]

Actions:
  install   Install build/DKMS dependencies, fetch & patch RTL8733BU driver for
            Linux 7.4, install via DKMS, configure log-level/naming/NM, and load.
  status    Show DKMS status, module info, and NetworkManager Wi-Fi state.
  revert    Unload module, remove DKMS package, and delete installed configs.
EOF
}

cmd_status() {
    log "USB device:"
    lsusb -d 0bda:b733 2>/dev/null || echo "  (0bda:b733 not detected)"
    log "DKMS status:"
    dkms status -m "$PKG_NAME" 2>/dev/null || true
    log "Module info:"
    modinfo 8733bu 2>/dev/null | head -n 6 || echo "  (8733bu module not installed)"
    log "NetworkManager devices:"
    nmcli device status 2>/dev/null || true
}

cmd_install() {
    require_root
    [[ -f "$PATCH_FILE" ]] || die "Patch file not found: $PATCH_FILE"

    local kver
    kver="$(uname -r)"
    log "Target kernel: $kver"

    log "Installing kernel headers and DKMS dependencies..."
    dnf install -y "kernel-devel-${kver}" kernel-devel-matched dkms git gcc make patch || \
        dnf install -y kernel-devel dkms git gcc make patch
    [[ -d "/lib/modules/${kver}/build" ]] || die "Kernel build directory missing: /lib/modules/${kver}/build"

    local tmpdir
    tmpdir="$(mktemp -d)"
    trap 'rm -rf "${tmpdir:-}"' EXIT

    log "Cloning RTL8733BU driver source..."
    git clone --depth 1 "$REPO_URL" "${tmpdir}/rtl8733bu"

    log "Applying Linux 7.4 patch: $PATCH_FILE"
    git -C "${tmpdir}/rtl8733bu" apply "$PATCH_FILE"

    log "Installing source tree to $SRC_DIR..."
    if dkms status -m "$PKG_NAME" -v "$PKG_VER" 2>/dev/null | grep -q "$PKG_NAME"; then
        dkms remove -m "$PKG_NAME" -v "$PKG_VER" --all --no-initrd 2>/dev/null || \
            dkms remove -m "$PKG_NAME" -v "$PKG_VER" --all || true
    fi
    rm -rf "$SRC_DIR"
    cp -a "${tmpdir}/rtl8733bu" "$SRC_DIR"
    rm -rf "${SRC_DIR}/.git"

    cat > "${SRC_DIR}/dkms.conf" <<'EOF'
PACKAGE_NAME="rtl8733bu"
PACKAGE_VERSION="1.0"
MAKE[0]="make -C ${kernel_source_dir} M=${dkms_tree}/${PACKAGE_NAME}/${PACKAGE_VERSION}/build CONFIG_RTL8733BU=m modules -j$(nproc)"
BUILT_MODULE_NAME[0]="8733bu"
DEST_MODULE_LOCATION[0]="/extra"
AUTOINSTALL="yes"
EOF

    log "Building and installing ${PKG_NAME}/${PKG_VER} via DKMS..."
    dkms add -m "$PKG_NAME" -v "$PKG_VER"
    dkms build -m "$PKG_NAME" -v "$PKG_VER" -k "$kver"
    dkms install -m "$PKG_NAME" -v "$PKG_VER" -k "$kver" --force
    systemctl enable --now dkms.service >/dev/null 2>&1 || true

    log "Writing module autoload, log-level, udev link, and NetworkManager configs..."
    echo "8733bu" > "$MODULES_LOAD_CONF"
    echo "options 8733bu rtw_drv_log_level=2" > "$MODPROBE_CONF"

    mkdir -p "$(dirname "$LINK_CONF")"
    cat > "$LINK_CONF" <<'EOF'
[Match]
Driver=rtl8733bu

[Link]
NamePolicy=kernel
EOF

    mkdir -p "$(dirname "$NM_CONF")"
    cat > "$NM_CONF" <<'EOF'
[keyfile]
unmanaged-devices=interface-name:wlan1
EOF

    depmod -a "$kver"
    udevadm control --reload-rules 2>/dev/null || true

    log "Reloading 8733bu module and NetworkManager..."
    modprobe -r 8733bu 2>/dev/null || true
    modprobe 8733bu
    systemctl reload-or-restart NetworkManager 2>/dev/null || true
    sleep 2

    log "Done."
    cmd_status
}

cmd_revert() {
    require_root
    log "Unloading 8733bu and removing DKMS package..."
    modprobe -r 8733bu 2>/dev/null || true
    dkms remove -m "$PKG_NAME" -v "$PKG_VER" --all 2>/dev/null || true
    rm -rf "$SRC_DIR" "$MODULES_LOAD_CONF" "$MODPROBE_CONF" "$LINK_CONF" "$NM_CONF"
    depmod -a
    systemctl reload-or-restart NetworkManager 2>/dev/null || true
    log "Reverted."
}

main() {
    case "$ACTION" in
        install)   cmd_install ;;
        status)    cmd_status ;;
        revert)    cmd_revert ;;
        -h|--help) usage ;;
        *)         die "Unknown action: $ACTION (use install, status, or revert)" ;;
    esac
}

main
