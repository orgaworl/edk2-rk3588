#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Alientek ATK-DLRK3588 (Fedora 45 / Linux 7.4)
# Hardware: Realtek RTL8733BU Bluetooth (USB 0bda:b733, IC RTL8723FU / project_id=19)
# Purpose:  Install rtl8723fu firmware blobs and build a patched mainline btrtl
#           DKMS module so Bluetooth firmware uploads cleanly and Classic/BLE work.
#
# Usage:
#   sudo ./bluetooth-rtl8733bu.sh [install|status|revert]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_FILE="${SCRIPT_DIR}/../patches/btrtl-rtl8733bu.patch"

PKG_NAME="btrtl-rtl8733bu"
PKG_VER="1.0"
SRC_DIR="/usr/src/${PKG_NAME}-${PKG_VER}"
FW_DIR="/lib/firmware/rtl_bt"
DEPMOD_CONF="/etc/depmod.d/btrtl-rtl8733bu.conf"

FW_BASE_URL="https://raw.githubusercontent.com/wirenboard/wb-firmware-realtek/main"
KERNEL_BT_BASE_URL="https://raw.githubusercontent.com/torvalds/linux/master/drivers/bluetooth"

ACTION="${1:-install}"

log()  { printf '[bluetooth-rtl8733bu] %s\n' "$*"; }
warn() { printf '[bluetooth-rtl8733bu] WARN: %s\n' "$*" >&2; }
die()  { printf '[bluetooth-rtl8733bu] ERROR: %s\n' "$*" >&2; exit 1; }

require_root() {
    [[ ${EUID:-$(id -u)} -eq 0 ]] || die "Please run as root (use sudo)."
}

usage() {
    cat <<'EOF'
Usage:
  sudo ./bluetooth-rtl8733bu.sh [install|status|revert]

Actions:
  install   Install rtl8723fu_fw/config blobs, fetch mainline btrtl.{c,h},
            apply RTL8733BU patch, install via DKMS, reload btusb/btrtl live,
            and verify firmware upload + Bluetooth controller state.
  status    Show firmware files, DKMS/modinfo state, dmesg, and bluetoothctl info.
  revert    Remove DKMS module, depmod override, and firmware blobs.
EOF
}

cmd_status() {
    log "Firmware blobs:"
    ls -la "${FW_DIR}/rtl8723fu_"* 2>/dev/null || echo "  (missing)"
    log "DKMS status:"
    dkms status -m "$PKG_NAME" 2>/dev/null || true
    log "Resolved btrtl module:"
    modinfo btrtl 2>/dev/null | head -n 5 || true
    log "Recent Bluetooth dmesg:"
    dmesg 2>/dev/null | grep -iE 'bluetooth|btrtl|rtl8723fu|hci0' | tail -n 15 || true
    log "Controller info:"
    bluetoothctl show 2>/dev/null | head -n 15 || true
}

cmd_install() {
    require_root
    [[ -f "$PATCH_FILE" ]] || die "Patch file not found: $PATCH_FILE"

    local kver
    kver="$(uname -r)"
    log "Target kernel: $kver"

    log "Installing kernel headers and DKMS dependencies..."
    dnf install -y "kernel-devel-${kver}" kernel-devel-matched dkms curl gcc make patch || \
        dnf install -y kernel-devel dkms curl gcc make patch
    [[ -d "/lib/modules/${kver}/build" ]] || die "Kernel build directory missing: /lib/modules/${kver}/build"

    log "Downloading rtl8723fu Bluetooth firmware to $FW_DIR..."
    mkdir -p "$FW_DIR"
    curl -fsSL --retry 3 "${FW_BASE_URL}/rtl8723fu_fw.bin" -o "${FW_DIR}/rtl8723fu_fw.bin"
    curl -fsSL --retry 3 "${FW_BASE_URL}/rtl8723fu_config.bin" -o "${FW_DIR}/rtl8723fu_config.bin"

    log "Preparing patched btrtl source in $SRC_DIR..."
    if dkms status -m "$PKG_NAME" -v "$PKG_VER" 2>/dev/null | grep -q "$PKG_NAME"; then
        dkms remove -m "$PKG_NAME" -v "$PKG_VER" --all --no-initrd 2>/dev/null || \
            dkms remove -m "$PKG_NAME" -v "$PKG_VER" --all || true
    fi
    rm -rf "$SRC_DIR"
    mkdir -p "$SRC_DIR"

    curl -fsSL --retry 3 "${KERNEL_BT_BASE_URL}/btrtl.c" -o "${SRC_DIR}/btrtl.c"
    curl -fsSL --retry 3 "${KERNEL_BT_BASE_URL}/btrtl.h" -o "${SRC_DIR}/btrtl.h"

    log "Applying patch: $PATCH_FILE"
    patch -d "$SRC_DIR" -p3 < "$PATCH_FILE"

    cat > "${SRC_DIR}/Makefile" <<'EOF'
obj-m += btrtl.o
ccflags-y += -I$(src)

KVER ?= $(shell uname -r)
KDIR ?= /lib/modules/$(KVER)/build

all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules

clean:
	$(MAKE) -C $(KDIR) M=$(PWD) clean
EOF

    cat > "${SRC_DIR}/dkms.conf" <<'EOF'
PACKAGE_NAME="btrtl-rtl8733bu"
PACKAGE_VERSION="1.0"
BUILT_MODULE_NAME[0]="btrtl"
DEST_MODULE_LOCATION[0]="/updates/dkms"
AUTOINSTALL="yes"
MAKE[0]="make KVER=${kernelver}"
EOF

    mkdir -p "$(dirname "$DEPMOD_CONF")"
    cat > "$DEPMOD_CONF" <<'EOF'
override btrtl * updates/dkms
override btrtl * extra
EOF

    log "Building and installing ${PKG_NAME}/${PKG_VER} via DKMS..."
    dkms add -m "$PKG_NAME" -v "$PKG_VER"
    dkms build -m "$PKG_NAME" -v "$PKG_VER" -k "$kver"
    dkms install -m "$PKG_NAME" -v "$PKG_VER" -k "$kver" --force
    systemctl enable --now dkms.service >/dev/null 2>&1 || true
    depmod -a "$kver"

    log "Reloading btrtl/btusb and starting bluetooth.service..."
    systemctl stop bluetooth 2>/dev/null || true
    modprobe -r btusb btrtl 2>/dev/null || true
    sleep 1
    modprobe btrtl
    modprobe btusb
    sleep 2
    systemctl enable --now bluetooth
    sleep 2

    log "Done."
    cmd_status
}

cmd_revert() {
    require_root
    log "Removing DKMS module, depmod override, and firmware blobs..."
    systemctl stop bluetooth 2>/dev/null || true
    modprobe -r btusb btrtl 2>/dev/null || true
    dkms remove -m "$PKG_NAME" -v "$PKG_VER" --all 2>/dev/null || true
    rm -rf "$SRC_DIR" "$DEPMOD_CONF" "${FW_DIR}/rtl8723fu_fw.bin" "${FW_DIR}/rtl8723fu_config.bin"
    depmod -a
    modprobe btusb 2>/dev/null || true
    systemctl start bluetooth 2>/dev/null || true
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
