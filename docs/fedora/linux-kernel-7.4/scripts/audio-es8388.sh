#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Alientek ATK-DLRK3588 (Fedora 45 / Linux 7.4)
# Hardware: ES8388 Analog Audio, 3.5mm Headphone Jack & Onboard Microphone (I2C7@0x11, I2S0)
# Purpose:
#   1. Enable ES8388 shared LRCK (Reg 0x2b = 0x80) and sane default ALSA mixer gains
#      (including differential mic phase inversion fix so PipeWire/browsers capture audio).
#   2. Run a lightweight jack-detection daemon (rk3588-es8388-jackd) that automatically
#      mutes the onboard speaker when 3.5mm headphones are plugged in and re-enables
#      the speaker when unplugged.
#
# Usage:
#   sudo ./audio-es8388.sh [install|status|revert]

set -euo pipefail

INIT_SCRIPT="/usr/local/sbin/rk3588-es8388-init.sh"
INIT_SERVICE="/etc/systemd/system/rk3588-es8388-init.service"
JACKD_SCRIPT="/usr/local/sbin/rk3588-es8388-jackd.py"
JACKD_SERVICE="/etc/systemd/system/rk3588-es8388-jackd.service"
ACTION="${1:-install}"

log() { printf '[audio-es8388] %s\n' "$*"; }
die() { printf '[audio-es8388] ERROR: %s\n' "$*" >&2; exit 1; }

require_root() {
    [[ ${EUID:-$(id -u)} -eq 0 ]] || die "Please run as root (use sudo)."
}

cmd_status() {
    log "Service status:"
    systemctl is-enabled rk3588-es8388-init.service 2>/dev/null || true
    systemctl is-active rk3588-es8388-jackd.service 2>/dev/null || true
    log "ES8388 Reg 0x2b (expect 0x80 for shared LRCK):"
    i2cget -f -y 7 0x11 0x2b 2>/dev/null || echo "  (i2cget failed or missing)"
    log "Headphone jack & speaker/mic state:"
    amixer -c Analog cget "iface=CARD,name='Headphones Jack'" 2>/dev/null | tail -n 1 || true
    amixer -c Analog sget 'Speaker' 2>/dev/null | tail -n 1 || true
    amixer -c Analog sget 'Headphones' 2>/dev/null | tail -n 1 || true
    amixer -c Analog sget 'Capture Polarity' 2>/dev/null | tail -n 1 || true
    amixer -c Analog sget 'Mic PGA' 2>/dev/null | tail -n 2 || true
}

cmd_install() {
    require_root
    command -v i2cset >/dev/null 2>&1 || dnf install -y i2c-tools alsa-utils

    cat > "$INIT_SCRIPT" <<'EOF'
#!/usr/bin/env bash
set -eu
for _ in $(seq 1 20); do
    [ -e /dev/i2c-7 ] && [ -e /proc/asound/Analog ] && break
    sleep 0.5
done

# Enable shared LRCK (SLRCK=1) and 256Fs clock ratio (12.288 MHz / 48 kHz)
i2cset -f -y 7 0x11 0x2b 0x80 || true
i2cset -f -y 7 0x11 0x0d 0x02 || true
i2cset -f -y 7 0x11 0x18 0x02 || true

# Unmute Headphones (Output 1), Speaker (Output 2), and Onboard Differential Mic (LIN2/RIN2)
# Note: J9 onboard mic is wired differentially across LIN2 (MIC2P) and RIN2 (MIC2N).
# In ES8388 Differential mode, L and R ADCs are 180 deg out of phase, which causes
# mono downmix ((L+R)/2) in PipeWire/browsers to cancel out to silence unless R is inverted.
amixer -c Analog sset 'Output 1' 30,30 >/dev/null 2>&1 || true
amixer -c Analog sset 'Output 2' 30,30 >/dev/null 2>&1 || true
amixer -c Analog sset 'PCM' 192,192 >/dev/null 2>&1 || true
amixer -c Analog sset 'Headphones' on >/dev/null 2>&1 || true
amixer -c Analog sset 'Capture Digital' 192,192 >/dev/null 2>&1 || true
amixer -c Analog sset 'Mic PGA' 8,8 >/dev/null 2>&1 || true
amixer -c Analog sset 'Differential Mux' 'Line 2' >/dev/null 2>&1 || true
amixer -c Analog sset 'Left PGA Mux' 'Differential' >/dev/null 2>&1 || true
amixer -c Analog sset 'Right PGA Mux' 'Differential' >/dev/null 2>&1 || true
amixer -c Analog sset 'Route' 'Stereo' >/dev/null 2>&1 || true
amixer -c Analog sset 'Capture Polarity' 'R Invert' >/dev/null 2>&1 || true

# Match initial Speaker state to current Headphones Jack state
if amixer -c Analog cget "iface=CARD,name='Headphones Jack'" 2>/dev/null | grep -q 'values=on'; then
    amixer -c Analog sset 'Speaker' off >/dev/null 2>&1 || true
else
    amixer -c Analog sset 'Speaker' on >/dev/null 2>&1 || true
fi
EOF
    chmod +x "$INIT_SCRIPT"

    cat > "$INIT_SERVICE" <<'EOF'
[Unit]
Description=ATK-DLRK3588 ES8388 shared LRCK (SLRCK) & ALSA mixer init
After=sound.target alsa-restore.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/rk3588-es8388-init.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

    cat > "$JACKD_SCRIPT" <<'EOF'
#!/usr/bin/env python3
"""Auto-switch ES8388 onboard speaker off/on when 3.5mm headphones are plugged/unplugged."""
import glob
import os
import struct
import subprocess
import time

EV_SW = 0x05
SW_HEADPHONE_INSERT = 0x02
EVENT_FMT = "<QQHHi"  # aarch64 struct input_event (24 bytes)
EVENT_SIZE = struct.calcsize(EVENT_FMT)


def apply_jack_state(inserted: bool) -> None:
    spk = "off" if inserted else "on"
    subprocess.run(["amixer", "-q", "-c", "Analog", "sset", "Headphones", "on"], check=False)
    subprocess.run(["amixer", "-q", "-c", "Analog", "sset", "Speaker", spk], check=False)


def sync_initial_state() -> None:
    res = subprocess.run(
        ["amixer", "-c", "Analog", "cget", "iface=CARD,name='Headphones Jack'"],
        capture_output=True, text=True, check=False,
    )
    apply_jack_state("values=on" in res.stdout)


def find_jack_event_dev() -> str | None:
    for p in sorted(glob.glob("/sys/class/input/event*/device/name")):
        try:
            name = open(p, "r", encoding="utf-8").read().strip()
        except OSError:
            continue
        if name == "Analog Headphones":
            ev = os.path.basename(os.path.dirname(os.path.dirname(p)))
            return f"/dev/input/{ev}"
    return None


def main() -> None:
    dev = None
    for _ in range(30):
        dev = find_jack_event_dev()
        if dev and os.path.exists(dev):
            break
        time.sleep(0.5)
    if not dev:
        raise SystemExit("Analog Headphones input device not found")

    sync_initial_state()
    with open(dev, "rb", buffering=0) as f:
        while True:
            raw = f.read(EVENT_SIZE)
            if not raw or len(raw) < EVENT_SIZE:
                time.sleep(0.2)
                continue
            _, _, ev_type, code, value = struct.unpack(EVENT_FMT, raw)
            if ev_type == EV_SW and code == SW_HEADPHONE_INSERT:
                apply_jack_state(bool(value))


if __name__ == "__main__":
    main()
EOF
    chmod +x "$JACKD_SCRIPT"

    cat > "$JACKD_SERVICE" <<'EOF'
[Unit]
Description=ATK-DLRK3588 ES8388 3.5mm Headphone / Speaker Auto-Switch Daemon
After=rk3588-es8388-init.service sound.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /usr/local/sbin/rk3588-es8388-jackd.py
Restart=on-failure
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable rk3588-es8388-init.service
    systemctl restart rk3588-es8388-init.service
    systemctl enable rk3588-es8388-jackd.service
    systemctl restart rk3588-es8388-jackd.service
    alsactl store || true
    log "Installed and activated ES8388 audio, mic, and 3.5mm headphone auto-switch services."
}

cmd_revert() {
    require_root
    systemctl disable --now rk3588-es8388-jackd.service 2>/dev/null || true
    systemctl disable --now rk3588-es8388-init.service 2>/dev/null || true
    rm -f "$JACKD_SERVICE" "$JACKD_SCRIPT" "$INIT_SERVICE" "$INIT_SCRIPT"
    systemctl daemon-reload
    log "Reverted ES8388 audio initialization and jack auto-switch services."
}

case "$ACTION" in
    install) cmd_install ;;
    status)  cmd_status ;;
    revert)  cmd_revert ;;
    *)       echo "Usage: sudo $0 [install|status|revert]"; exit 1 ;;
esac
