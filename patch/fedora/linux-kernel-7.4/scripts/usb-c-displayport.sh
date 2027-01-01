#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Alientek ATK-DLRK3588 (Fedora 45 / Linux 7.4)
# Hardware: USB-C DisplayPort (DP0 / DP1 over FUSB302 + USBDP PHY + DW-DP)
# Purpose:  Build and install patched dw-dp DKMS module adding next_bridge
#           attachment (aux_bridge -> aux_hpd_bridge) and OOB HPD FORCE_HPD
#           handling for USB-C DisplayPort Alt Mode.
#
# Prerequisite:
#   UEFI firmware must contain the updated mainline DTS with USB-C altmodes,
#   usbdp_phy0/1 ports, and dp0_out/dp1_out endpoints.
#
# Usage:
#   sudo ./usb-c-displayport.sh [install|status|revert]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_FILE="${SCRIPT_DIR}/../patches/dw-dp-rk3588-typec-hpd.patch"

PKG_NAME="dw-dp-rk3588-typec"
PKG_VER="1.0"
SRC_DIR="/usr/src/${PKG_NAME}-${PKG_VER}"
DEPMOD_CONF="/etc/depmod.d/dw-dp-rk3588-typec.conf"
DW_DP_URL="https://raw.githubusercontent.com/torvalds/linux/master/drivers/gpu/drm/bridge/synopsys/dw-dp.c"

ACTION="${1:-install}"

log()  { printf '[usb-c-displayport] %s\n' "$*"; }
warn() { printf '[usb-c-displayport] WARN: %s\n' "$*" >&2; }
die()  { printf '[usb-c-displayport] ERROR: %s\n' "$*" >&2; exit 1; }

require_root() {
    [[ ${EUID:-$(id -u)} -eq 0 ]] || die "Please run as root (use sudo)."
}

usage() {
    cat <<'EOF'
Usage:
  sudo ./usb-c-displayport.sh [install|status|revert]

Actions:
  install   Fetch mainline dw-dp.c, apply USB-C OOB HPD patch, build & install
            dw-dp-rk3588-typec/1.0 via DKMS (updates initramfs via dracut).
  status    Inspect DKMS/modinfo state, auxiliary bridges, Type-C altmodes,
            and DRM DP connector status.
  revert    Remove DKMS module and depmod override (restores stock dw-dp).
EOF
}

cmd_status() {
    log "DKMS status:"
    dkms status -m "$PKG_NAME" 2>/dev/null || true
    log "Resolved dw_dp module:"
    modinfo dw_dp 2>/dev/null | head -n 6 || true
    log "Auxiliary DRM bridges (expected aux_bridge & aux_hpd_bridge):"
    ls -1 /sys/bus/auxiliary/devices/ 2>/dev/null | grep -E 'aux_bridge|aux_hpd_bridge' || echo "  (missing - check UEFI mainline DTS)"
    log "Type-C DisplayPort Alt Mode status:"
    for d in /sys/class/typec/port*/port*-partner/port*-partner.*/displayport; do
        [[ -d "$d" ]] || continue
        printf '  %s: hpd=%s pin=%s conf=%s\n' \
            "$(basename "$(dirname "$(dirname "$d")")")" \
            "$(cat "$d/hpd" 2>/dev/null || echo '?')" \
            "$(cat "$d/pin_assignment" 2>/dev/null || echo '?')" \
            "$(cat "$d/configuration" 2>/dev/null || echo '?')"
    done
    log "DRM DP connectors:"
    for c in /sys/class/drm/card*-DP-*; do
        [[ -d "$c" ]] || continue
        printf '  %s: status=%s enabled=%s top_mode=%s\n' \
            "$(basename "$c")" \
            "$(cat "$c/status" 2>/dev/null || echo '?')" \
            "$(cat "$c/enabled" 2>/dev/null || echo '?')" \
            "$(head -n 1 "$c/modes" 2>/dev/null || echo 'none')"
    done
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

    log "Preparing patched dw-dp source in $SRC_DIR..."
    if dkms status -m "$PKG_NAME" -v "$PKG_VER" 2>/dev/null | grep -q "$PKG_NAME"; then
        dkms remove -m "$PKG_NAME" -v "$PKG_VER" --all --no-initrd 2>/dev/null || \
            dkms remove -m "$PKG_NAME" -v "$PKG_VER" --all || true
    fi
    rm -rf "$SRC_DIR"
    mkdir -p "$SRC_DIR"

    curl -fsSL --retry 3 "$DW_DP_URL" -o "${SRC_DIR}/dw-dp.c"

    log "Applying patch: $PATCH_FILE"
    patch -d "$SRC_DIR" -p6 < "$PATCH_FILE"

    cat > "${SRC_DIR}/Makefile" <<'EOF'
obj-m += dw-dp.o

KVER ?= $(shell uname -r)
KDIR ?= /lib/modules/$(KVER)/build

all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules

clean:
	$(MAKE) -C $(KDIR) M=$(PWD) clean
EOF

    cat > "${SRC_DIR}/dkms.conf" <<'EOF'
PACKAGE_NAME="dw-dp-rk3588-typec"
PACKAGE_VERSION="1.0"
BUILT_MODULE_NAME[0]="dw-dp"
DEST_MODULE_LOCATION[0]="/updates/dkms"
AUTOINSTALL="yes"
MAKE[0]="make KVER=${kernelver}"
EOF

    mkdir -p "$(dirname "$DEPMOD_CONF")"
    cat > "$DEPMOD_CONF" <<'EOF'
override dw-dp * updates/dkms
override dw-dp * extra
EOF

    log "Building and installing ${PKG_NAME}/${PKG_VER} via DKMS (this updates initramfs)..."
    dkms add -m "$PKG_NAME" -v "$PKG_VER"
    dkms build -m "$PKG_NAME" -v "$PKG_VER" -k "$kver"
    dkms install -m "$PKG_NAME" -v "$PKG_VER" -k "$kver" --force
    systemctl enable --now dkms.service >/dev/null 2>&1 || true
    depmod -a "$kver"

    log "Done. Please reboot so rockchipdrm binds the patched dw_dp module."
    cmd_status
}

cmd_revert() {
    require_root
    log "Removing DKMS module and depmod override..."
    dkms remove -m "$PKG_NAME" -v "$PKG_VER" --all 2>/dev/null || true
    rm -rf "$SRC_DIR" "$DEPMOD_CONF"
    depmod -a
    log "Reverted. Please reboot to restore the stock dw_dp module."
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
