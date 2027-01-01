#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Alientek ATK-DLRK3588 (Fedora 45 / Linux 7.4)
# Hardware: Onboard eMMC (/dev/mmcblk0)
# Purpose:  Repair backup GPT header location after flashing RK3588_NOR_FLASH.img
#           to onboard eMMC, without touching existing partitions.
#
# Usage:
#   sudo ./emmc.sh [install|status] [--device /dev/mmcblk0]

set -euo pipefail

DEVICE="/dev/mmcblk0"
ACTION="install"

log()  { printf '[emmc] %s\n' "$*"; }
warn() { printf '[emmc] WARN: %s\n' "$*" >&2; }
die()  { printf '[emmc] ERROR: %s\n' "$*" >&2; exit 1; }

require_root() {
    [[ ${EUID:-$(id -u)} -eq 0 ]] || die "Please run as root (use sudo)."
}

usage() {
    cat <<'EOF'
Usage:
  sudo ./emmc.sh [install|status] [--device /dev/mmcblk0]

Actions:
  install   Install gdisk/parted if missing, relocate backup GPT header to end of
            eMMC (sgdisk -e), refresh partition table, and verify GPT integrity.
  status    Inspect eMMC device and verify GPT table status (read-only).
EOF
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            install|status)
                ACTION="$1"
                shift
                ;;
            --device)
                [[ $# -ge 2 ]] || die "--device requires a path (e.g. /dev/mmcblk0)"
                DEVICE="$2"
                shift 2
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                die "Unknown argument: $1"
                ;;
        esac
    done
}

cmd_status() {
    [[ -b "$DEVICE" ]] || die "Block device not found: $DEVICE"
    log "Device: $DEVICE"
    lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS "$DEVICE" || true
    if command -v sgdisk >/dev/null 2>&1; then
        sgdisk -v "$DEVICE" || true
    else
        warn "sgdisk not installed; run 'sudo ./emmc.sh install' to install and verify."
    fi
}

cmd_install() {
    require_root
    [[ -b "$DEVICE" ]] || die "Block device not found: $DEVICE"

    if ! command -v sgdisk >/dev/null 2>&1 || ! command -v partprobe >/dev/null 2>&1; then
        log "Installing gdisk and parted..."
        dnf install -y gdisk parted
    fi

    log "Relocating backup GPT header to end of $DEVICE (preserving partitions)..."
    sgdisk -e "$DEVICE"

    log "Refreshing kernel partition table..."
    partprobe "$DEVICE" 2>/dev/null || true
    sync

    log "Verifying GPT integrity on $DEVICE..."
    sgdisk -v "$DEVICE"
    parted -s "$DEVICE" print || true
    log "Done."
}

main() {
    parse_args "$@"
    case "$ACTION" in
        install) cmd_install ;;
        status)  cmd_status ;;
    esac
}

main "$@"
