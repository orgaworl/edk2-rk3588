#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Alientek ATK-DLRK3588 (Fedora 45 / Linux 7.4)
# Hardware: Dual Gigabit Ethernet (GMAC0/GMAC1, Realtek RTL8211F PHY)
# Purpose:  Blacklist broken mainline 'realtek' PHY driver so both GMAC ports
#           fall back cleanly to 'Generic PHY' (1000Mb/s Full Duplex).
#
# Usage:
#   sudo ./ethernet-rtl8211f.sh [install|status|revert] [--disable-wait-online]

set -euo pipefail

BLACKLIST_CONF="/etc/modprobe.d/blacklist-realtek.conf"
DRACUT_CONF="/etc/dracut.conf.d/99-omit-realtek-phy.conf"
ACTION="install"
DISABLE_WAIT_ONLINE=0

log()  { printf '[ethernet-rtl8211f] %s\n' "$*"; }
warn() { printf '[ethernet-rtl8211f] WARN: %s\n' "$*" >&2; }
die()  { printf '[ethernet-rtl8211f] ERROR: %s\n' "$*" >&2; exit 1; }

require_root() {
    [[ ${EUID:-$(id -u)} -eq 0 ]] || die "Please run as root (use sudo)."
}

usage() {
    cat <<'EOF'
Usage:
  sudo ./ethernet-rtl8211f.sh [install|status|revert] [--disable-wait-online]

Actions:
  install   Blacklist 'realtek' PHY module, omit it from initramfs via dracut,
            and regenerate initramfs so GMAC0/GMAC1 use Generic PHY.
  status    Show loaded PHY driver, MDIO bindings, and ethtool link status.
  revert    Remove blacklist/dracut configs and regenerate initramfs.

Options:
  --disable-wait-online  Also disable NetworkManager-wait-online.service to
                         speed up boot when no Ethernet cable is attached.
EOF
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            install|status|revert)
                ACTION="$1"
                shift
                ;;
            --disable-wait-online)
                DISABLE_WAIT_ONLINE=1
                shift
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
    log "Loaded realtek module:"
    lsmod | grep -w realtek || echo "  (none - Generic PHY active)"

    log "MDIO PHY driver bindings:"
    for phy in /sys/bus/mdio_bus/devices/stmmac-*; do
        [[ -e "$phy" ]] || continue
        local drv
        drv="$(readlink -f "$phy/driver" 2>/dev/null || echo 'unbound')"
        printf '  %s -> %s\n' "$(basename "$phy")" "$(basename "$drv")"
    done

    log "Ethernet link status:"
    for iface in end0 end1 eth0 eth1; do
        [[ -d "/sys/class/net/$iface" ]] || continue
        ip -br addr show "$iface" || true
        if command -v ethtool >/dev/null 2>&1; then
            ethtool "$iface" 2>/dev/null | grep -E 'Speed:|Duplex:|Link detected:' | sed 's/^/  /' || true
        fi
    done
}

cmd_install() {
    require_root

    log "Writing $BLACKLIST_CONF..."
    cat > "$BLACKLIST_CONF" <<'EOF'
# Workaround for RK3588 RTL8211F PHYSR page-switch bug in mainline realtek PHY driver.
# Forces stmmac/rk_gmac-dwmac to use Generic PHY at 1000Mb/s Full Duplex.
blacklist realtek
install realtek /bin/true
EOF

    log "Writing $DRACUT_CONF..."
    mkdir -p "$(dirname "$DRACUT_CONF")"
    cat > "$DRACUT_CONF" <<'EOF'
omit_drivers+=" realtek "
EOF

    if [[ $DISABLE_WAIT_ONLINE -eq 1 ]]; then
        log "Disabling NetworkManager-wait-online.service..."
        systemctl disable NetworkManager-wait-online.service 2>/dev/null || true
    fi

    log "Regenerating initramfs for kernel $(uname -r)..."
    dracut --force --kver "$(uname -r)"

    log "Done. Please reboot for Generic PHY to bind cleanly on both GMAC ports."
    cmd_status
}

cmd_revert() {
    require_root
    log "Removing $BLACKLIST_CONF and $DRACUT_CONF..."
    rm -f "$BLACKLIST_CONF" "$DRACUT_CONF"

    log "Regenerating initramfs for kernel $(uname -r)..."
    dracut --force --kver "$(uname -r)"

    log "Reverted. Please reboot to restore the default realtek PHY driver."
}

main() {
    parse_args "$@"
    case "$ACTION" in
        install) cmd_install ;;
        status)  cmd_status ;;
        revert)  cmd_revert ;;
    esac
}

main "$@"
