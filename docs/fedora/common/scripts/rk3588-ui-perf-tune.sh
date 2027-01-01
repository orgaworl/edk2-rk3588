#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# RK3588 (Alientek ATK-DLRK3588 / Fedora Mainline) UI & System Performance Tuning Script
#
# Diagnosed bottlenecks addressed:
#   1. Mali-G610 (panthor) devfreq defaults to simple_ondemand with 50ms polling
#      and stays at 300MHz >97% of the time, causing UI animation frame drops.
#   2. tuned defaults to "balanced", keeping A76 big cores conservative and deep
#      idle wakeup latency higher during interactive bursts.
#   3. Optional GNOME Wayland tweaks (avoiding fractional scaling overhead,
#      switching GTK4 GSK_RENDERER, disabling AC auto-suspend).
#
# Usage:
#   sudo ./rk3588-ui-perf-tune.sh apply [--gpu-mode performance|responsive]
#   ./rk3588-ui-perf-tune.sh status
#   sudo ./rk3588-ui-perf-tune.sh revert
#   ./rk3588-ui-perf-tune.sh gnome-tune [--gsk ngl|vulkan|auto] [--text-scale 1.25] [--disable-ac-suspend]

set -euo pipefail

GPU_DEVFREQ="/sys/class/devfreq/fb000000.gpu"
SERVICE_PATH="/etc/systemd/system/rk3588-gpu-perf.service"
MODULES_CONF="/etc/modules-load.d/rk3588-gpu-perf.conf"
SYSCTL_CONF="/etc/sysctl.d/99-rk3588-ui.conf"
INSTALL_BIN="/usr/local/bin/rk3588-ui-perf-tune.sh"

log() {
    printf '[rk3588-tune] %s\n' "$*"
}

warn() {
    printf '[rk3588-tune] WARN: %s\n' "$*" >&2
}

die() {
    printf '[rk3588-tune] ERROR: %s\n' "$*" >&2
    exit 1
}

require_root() {
    if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
        die "This command requires root privileges (use sudo)."
    fi
}

usage() {
    cat <<'EOF'
Usage:
  sudo rk3588-ui-perf-tune.sh apply [--gpu-mode performance|responsive]
      Apply GPU devfreq tuning, CPU/system tuned latency-performance profile,
      desktop scheduler autogroup sysctl, and install systemd persistence.
      --gpu-mode performance  Lock Mali-G610 at 1000MHz (default; lowest UI latency)
      --gpu-mode responsive   Keep simple_ondemand with 600MHz min_freq + 10ms polling

  rk3588-ui-perf-tune.sh status
      Show current GPU/CPU frequencies, governors, tuned profile, thermals,
      fan cooling state, and GNOME scaling/renderer configuration.

  sudo rk3588-ui-perf-tune.sh revert
      Restore Fedora defaults (simple_ondemand 300MHz/50ms, tuned balanced)
      and remove installed systemd/sysctl/module configs.

  rk3588-ui-perf-tune.sh gnome-tune [options]
      Run as your desktop user (without sudo) to apply optional GNOME UI tweaks:
      --gsk ngl|vulkan|auto   Set GTK4 GSK_RENDERER in ~/.config/environment.d/
      --text-scale <factor>   Set GNOME text-scaling-factor (e.g. 1.25 with 100% display scale)
      --disable-ac-suspend    Disable automatic suspend while on AC power
EOF
}

apply_gpu_now() {
    local mode="${1:-performance}"

    if [[ ! -d "$GPU_DEVFREQ" ]]; then
        warn "GPU devfreq node $GPU_DEVFREQ not found (is panthor loaded?)."
        return 0
    fi

    local max_freq
    max_freq="$(cat "$GPU_DEVFREQ/max_freq" 2>/dev/null || echo 1000000000)"

    case "$mode" in
        performance)
            modprobe governor_performance 2>/dev/null || true
            if grep -qw performance "$GPU_DEVFREQ/available_governors" 2>/dev/null; then
                echo performance > "$GPU_DEVFREQ/governor"
                log "GPU governor set to 'performance' (cur_freq=$(cat "$GPU_DEVFREQ/cur_freq") Hz)."
            else
                warn "governor_performance unavailable; pinning min_freq=$max_freq instead."
                echo "$max_freq" > "$GPU_DEVFREQ/min_freq"
            fi
            ;;
        responsive)
            echo simple_ondemand > "$GPU_DEVFREQ/governor"
            echo 600000000 > "$GPU_DEVFREQ/min_freq"
            echo 10 > "$GPU_DEVFREQ/polling_interval"
            log "GPU set to responsive simple_ondemand (min_freq=600MHz, polling=10ms)."
            ;;
        *)
            die "Unknown --gpu-mode: $mode (expected 'performance' or 'responsive')."
            ;;
    esac
}

install_gpu_persistence() {
    local mode="${1:-performance}"
    local modprobe_bin
    modprobe_bin="$(command -v modprobe || echo /usr/sbin/modprobe)"

    if [[ "$mode" == "performance" ]]; then
        cat > "$MODULES_CONF" <<'EOF'
# Load devfreq performance governor for RK3588 Mali-G610 (panthor)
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

    systemctl daemon-reload
    systemctl enable rk3588-gpu-perf.service >/dev/null
    log "Installed and enabled $SERVICE_PATH (mode=$mode)."
}

cmd_apply() {
    require_root
    local gpu_mode="performance"

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --gpu-mode)
                [[ $# -ge 2 ]] || die "--gpu-mode requires an argument"
                gpu_mode="$2"
                shift 2
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                die "Unknown option for apply: $1"
                ;;
        esac
    done

    # 1. GPU devfreq tuning + boot persistence
    apply_gpu_now "$gpu_mode"
    install_gpu_persistence "$gpu_mode"

    # 2. CPU & system latency-performance profile via tuned (persists automatically)
    if command -v tuned-adm >/dev/null 2>&1; then
        systemctl enable --now tuned.service >/dev/null 2>&1 || true
        tuned-adm profile latency-performance
        log "tuned profile switched to: $(tuned-adm active)"
    else
        warn "tuned-adm not installed; setting CPU cpufreq policies to performance directly."
        for gov in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor; do
            [[ -w "$gov" ]] && echo performance > "$gov"
        done
    fi

    # 3. Desktop interactive scheduler autogrouping
    cat > "$SYSCTL_CONF" <<'EOF'
# Improve desktop UI responsiveness under background CPU load (e.g., builds/dnf)
kernel.sched_autogroup_enabled = 1
EOF
    sysctl -p "$SYSCTL_CONF" >/dev/null
    log "Applied $SYSCTL_CONF (sched_autogroup_enabled=1)."

    # 4. Install self to /usr/local/bin if invoked from elsewhere
    local self_path
    self_path="$(readlink -f "$0" 2>/dev/null || echo "$0")"
    if [[ -f "$self_path" && "$self_path" != "$INSTALL_BIN" ]]; then
        install -m 0755 "$self_path" "$INSTALL_BIN"
        log "Saved script copy to $INSTALL_BIN."
    fi

    echo
    cmd_status
}

cmd_revert() {
    require_root

    if systemctl list-unit-files rk3588-gpu-perf.service >/dev/null 2>&1; then
        systemctl disable rk3588-gpu-perf.service >/dev/null 2>&1 || true
    fi
    rm -f "$SERVICE_PATH" "$MODULES_CONF" "$SYSCTL_CONF"
    systemctl daemon-reload

    if [[ -d "$GPU_DEVFREQ" ]]; then
        echo simple_ondemand > "$GPU_DEVFREQ/governor" 2>/dev/null || true
        echo 300000000 > "$GPU_DEVFREQ/min_freq" 2>/dev/null || true
        echo 50 > "$GPU_DEVFREQ/polling_interval" 2>/dev/null || true
        log "GPU devfreq restored to simple_ondemand (300MHz min, 50ms polling)."
    fi

    if command -v tuned-adm >/dev/null 2>&1; then
        tuned-adm profile balanced
        log "tuned profile restored to: $(tuned-adm active)"
    fi

    sysctl -w kernel.sched_autogroup_enabled=0 >/dev/null 2>&1 || true
    log "Reverted RK3588 performance tuning to Fedora defaults."

    echo
    cmd_status
}

cmd_gnome_tune() {
    if [[ ${EUID:-$(id -u)} -eq 0 ]]; then
        die "Run 'gnome-tune' as your normal desktop user (without sudo)."
    fi

    local gsk=""
    local text_scale=""
    local disable_ac_suspend=0

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --gsk)
                [[ $# -ge 2 ]] || die "--gsk requires ngl|vulkan|auto"
                gsk="$2"
                shift 2
                ;;
            --text-scale)
                [[ $# -ge 2 ]] || die "--text-scale requires a float (e.g. 1.25)"
                text_scale="$2"
                shift 2
                ;;
            --disable-ac-suspend)
                disable_ac_suspend=1
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                die "Unknown option for gnome-tune: $1"
                ;;
        esac
    done

    export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$(id -u)/bus}"

    if [[ -n "$text_scale" ]]; then
        gsettings set org.gnome.desktop.interface text-scaling-factor "$text_scale"
        log "Set GNOME text-scaling-factor=$text_scale (pair with 100% display scale in Settings -> Displays)."
    fi

    if [[ "$disable_ac_suspend" -eq 1 ]]; then
        gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing'
        log "Disabled automatic suspend on AC power."
    fi

    if [[ -n "$gsk" ]]; then
        local env_dir="$HOME/.config/environment.d"
        local env_file="$env_dir/90-rk3588-ui.conf"
        mkdir -p "$env_dir"
        case "$gsk" in
            ngl|vulkan)
                printf 'GSK_RENDERER=%s\n' "$gsk" > "$env_file"
                log "Wrote GSK_RENDERER=$gsk to $env_file (takes effect on next login)."
                ;;
            auto)
                rm -f "$env_file"
                log "Removed $env_file (restored GTK4 automatic renderer selection)."
                ;;
            *)
                die "Invalid --gsk value: $gsk (expected ngl, vulkan, or auto)."
                ;;
        esac
    fi
}

cmd_status() {
    echo "=== GPU (Mali-G610 / panthor) ==="
    if [[ -d "$GPU_DEVFREQ" ]]; then
        printf '  governor:         %s\n' "$(cat "$GPU_DEVFREQ/governor")"
        printf '  cur_freq:         %s MHz\n' "$(( $(cat "$GPU_DEVFREQ/cur_freq") / 1000000 ))"
        printf '  min/max_freq:     %s / %s MHz\n' \
            "$(( $(cat "$GPU_DEVFREQ/min_freq") / 1000000 ))" \
            "$(( $(cat "$GPU_DEVFREQ/max_freq") / 1000000 ))"
        if [[ -r "$GPU_DEVFREQ/polling_interval" ]]; then
            printf '  polling_interval: %s ms\n' "$(cat "$GPU_DEVFREQ/polling_interval")"
        fi
    else
        echo "  (not available)"
    fi

    echo "=== CPU (cpufreq) ==="
    for p in /sys/devices/system/cpu/cpufreq/policy*; do
        [[ -d "$p" ]] || continue
        local name cur max gov
        name="$(basename "$p")"
        cur="$(( $(cat "$p/scaling_cur_freq") / 1000 ))"
        max="$(( $(cat "$p/scaling_max_freq") / 1000 ))"
        gov="$(cat "$p/scaling_governor")"
        printf '  %-8s %4d / %4d MHz  governor=%s\n' "$name:" "$cur" "$max" "$gov"
    done

    echo "=== System Tuning & Persistence ==="
    if command -v tuned-adm >/dev/null 2>&1; then
        printf '  tuned:            %s\n' "$(tuned-adm active 2>/dev/null || echo unknown)"
    fi
    printf '  autogroup:        %s\n' "$(cat /proc/sys/kernel/sched_autogroup_enabled 2>/dev/null || echo N/A)"
    printf '  gpu-perf.service: %s\n' "$(systemctl is-enabled rk3588-gpu-perf.service 2>/dev/null || echo not-installed)"

    echo "=== Thermals & Fan ==="
    for tz in /sys/class/thermal/thermal_zone*; do
        [[ -d "$tz" ]] || continue
        local ttype tval
        ttype="$(cat "$tz/type")"
        tval="$(cat "$tz/temp")"
        printf '  %-20s %d.%d C\n' "${ttype}:" "$((tval / 1000))" "$(((tval % 1000) / 100))"
    done
    if [[ -r /sys/class/thermal/cooling_device0/cur_state ]]; then
        printf '  %-20s state %s / %s\n' \
            "$(cat /sys/class/thermal/cooling_device0/type):" \
            "$(cat /sys/class/thermal/cooling_device0/cur_state)" \
            "$(cat /sys/class/thermal/cooling_device0/max_state)"
    fi

    echo "=== Display Scaling Hint ==="
    local target_home="$HOME"
    if [[ -n "${SUDO_USER:-}" ]]; then
        target_home="$(getent passwd "$SUDO_USER" | cut -d: -f6)"
    fi
    if [[ -f "$target_home/.config/monitors.xml" ]]; then
        grep -E '<(width|height|rate|scale)>' "$target_home/.config/monitors.xml" | sed 's/^[[:space:]]*/  /'
    else
        echo "  (no monitors.xml found)"
    fi
    if [[ -f "$target_home/.config/environment.d/90-rk3588-ui.conf" ]]; then
        sed 's/^/  env: /' "$target_home/.config/environment.d/90-rk3588-ui.conf"
    fi
}

main() {
    local subcmd="${1:-apply}"
    if [[ $# -gt 0 ]]; then
        shift
    fi

    case "$subcmd" in
        apply)      cmd_apply "$@" ;;
        status)     cmd_status ;;
        revert)     cmd_revert ;;
        gnome-tune) cmd_gnome_tune "$@" ;;
        -h|--help)  usage ;;
        *)          die "Unknown command: $subcmd (try --help)" ;;
    esac
}

main "$@"
