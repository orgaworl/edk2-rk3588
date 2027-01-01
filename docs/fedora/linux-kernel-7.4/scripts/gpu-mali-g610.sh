#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Alientek ATK-DLRK3588 (Fedora 45 / Linux 7.4)
# Hardware: Mali-G610 GPU (panthor) + RK3588 UI/CPU Performance Tuning
# Purpose:
#   1. Add modprobe softdep for panthor to prevent early-boot devfreq governor
#      (-22) probe race in Linux 7.4.
#   2. Tune Mali-G610 devfreq governor (default: performance @ max freq) and
#      persist across reboots via systemd service.
#   3. Apply latency-performance tuned profile and desktop scheduler sysctl.
#
# Usage:
#   sudo ./gpu-mali-g610.sh [install|status|revert] [--mode performance|responsive]

set -euo pipefail

GPU_DEVFREQ="/sys/class/devfreq/fb000000.gpu"
SOFTDEP_CONF="/etc/modprobe.d/panthor-softdep.conf"
MODULES_CONF="/etc/modules-load.d/rk3588-gpu-perf.conf"
SYSCTL_CONF="/etc/sysctl.d/99-rk3588-ui.conf"
SERVICE_PATH="/etc/systemd/system/rk3588-gpu-perf.service"

ACTION="install"
GPU_MODE="performance"

log()  { printf '[gpu-mali-g610] %s\n' "$*"; }
warn() { printf '[gpu-mali-g610] WARN: %s\n' "$*" >&2; }
die()  { printf '[gpu-mali-g610] ERROR: %s\n' "$*" >&2; exit 1; }

require_root() {
    [[ ${EUID:-$(id -u)} -eq 0 ]] || die "Please run as root (use sudo)."
}

usage() {
    cat <<'EOF'
Usage:
  sudo ./gpu-mali-g610.sh [install|status|revert] [--mode performance|responsive]

Actions:
  install   Configure panthor governor softdep, apply GPU devfreq & CPU/UI
            tuning, and enable persistent rk3588-gpu-perf.service.
  status    Show Mali-G610 frequency/governor, CPU frequencies, and tuned state.
  revert    Restore default simple_ondemand governor, balanced tuned profile,
            and remove installed configs/service.

Options:
  --mode performance  Lock Mali-G610 at max frequency (default, lowest UI latency).
  --mode responsive   Use simple_ondemand with 600MHz min_freq + 10ms polling.
EOF
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            install|status|revert)
                ACTION="$1"
                shift
                ;;
            --mode)
                [[ $# -ge 2 ]] || die "--mode requires 'performance' or 'responsive'"
                GPU_MODE="$2"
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
    if [[ -d "$GPU_DEVFREQ" ]]; then
        log "Mali-G610 (panthor) devfreq:"
        printf '  governor=%s cur_freq=%s Hz min=%s max=%s\n' \
            "$(cat "$GPU_DEVFREQ/governor" 2>/dev/null || echo '?')" \
            "$(cat "$GPU_DEVFREQ/cur_freq" 2>/dev/null || echo '?')" \
            "$(cat "$GPU_DEVFREQ/min_freq" 2>/dev/null || echo '?')" \
            "$(cat "$GPU_DEVFREQ/max_freq" 2>/dev/null || echo '?')"
    else
        warn "GPU devfreq path not found: $GPU_DEVFREQ"
    fi

    log "Softdep & service:"
    [[ -f "$SOFTDEP_CONF" ]] && echo "  $SOFTDEP_CONF: present" || echo "  $SOFTDEP_CONF: absent"
    systemctl is-enabled rk3588-gpu-perf.service 2>/dev/null | sed 's/^/  rk3588-gpu-perf.service: /' || true

    if command -v tuned-adm >/dev/null 2>&1; then
        log "tuned profile: $(tuned-adm active 2>/dev/null || echo 'unknown')"
    fi
}

cmd_install() {
    require_root
    [[ "$GPU_MODE" == "performance" || "$GPU_MODE" == "responsive" ]] || \
        die "Invalid --mode: $GPU_MODE (use 'performance' or 'responsive')"

    log "Installing panthor devfreq governor softdep ($SOFTDEP_CONF)..."
    cat > "$SOFTDEP_CONF" <<'EOF'
# Ensure devfreq governors are loaded before panthor probes during early boot
softdep panthor pre: governor_simpleondemand governor_performance
EOF

    local modprobe_bin
    modprobe_bin="$(command -v modprobe || echo /usr/sbin/modprobe)"

    if [[ "$GPU_MODE" == "performance" ]]; then
        cat > "$MODULES_CONF" <<'EOF'
governor_performance
EOF
        cat > "$SERVICE_PATH" <<EOF
[Unit]
Description=RK3588 Mali-G610 GPU Performance Tuning (mode: performance)
After=systemd-modules-load.service local-fs.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=${modprobe_bin} governor_performance
ExecStart=/usr/bin/bash -c 'for ((i=0;i<20;i++)); do [ -w ${GPU_DEVFREQ}/governor ] && break; sleep 0.5; done; if [ -w ${GPU_DEVFREQ}/governor ]; then echo performance > ${GPU_DEVFREQ}/governor; fi'

[Install]
WantedBy=multi-user.target
EOF
    else
        rm -f "$MODULES_CONF"
        cat > "$SERVICE_PATH" <<EOF
[Unit]
Description=RK3588 Mali-G610 GPU Responsive Tuning (mode: responsive)
After=systemd-modules-load.service local-fs.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/bin/bash -c 'for ((i=0;i<20;i++)); do [ -w ${GPU_DEVFREQ}/governor ] && break; sleep 0.5; done; if [ -w ${GPU_DEVFREQ}/governor ]; then echo simple_ondemand > ${GPU_DEVFREQ}/governor; echo 600000000 > ${GPU_DEVFREQ}/min_freq; echo 10 > ${GPU_DEVFREQ}/polling_interval; fi'

[Install]
WantedBy=multi-user.target
EOF
    fi

    cat > "$SYSCTL_CONF" <<'EOF'
kernel.sched_autogroup_enabled = 1
EOF
    sysctl --system >/dev/null 2>&1 || true

    systemctl daemon-reload
    systemctl enable --now rk3588-gpu-perf.service

    if command -v tuned-adm >/dev/null 2>&1; then
        log "Setting tuned profile to latency-performance..."
        systemctl enable --now tuned.service >/dev/null 2>&1 || true
        tuned-adm profile latency-performance || true
    fi

    log "Done."
    cmd_status
}

cmd_revert() {
    require_root
    log "Reverting Mali-G610 GPU & UI tuning..."
    systemctl disable --now rk3588-gpu-perf.service 2>/dev/null || true
    rm -f "$SERVICE_PATH" "$MODULES_CONF" "$SYSCTL_CONF" "$SOFTDEP_CONF"
    systemctl daemon-reload

    if [[ -w "$GPU_DEVFREQ/governor" ]]; then
        echo simple_ondemand > "$GPU_DEVFREQ/governor" 2>/dev/null || true
        echo 300000000 > "$GPU_DEVFREQ/min_freq" 2>/dev/null || true
        echo 50 > "$GPU_DEVFREQ/polling_interval" 2>/dev/null || true
    fi

    if command -v tuned-adm >/dev/null 2>&1; then
        tuned-adm profile balanced 2>/dev/null || true
    fi
    log "Reverted."
    cmd_status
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
