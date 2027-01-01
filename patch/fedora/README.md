# Fedora Setup Scripts (ATK-DLRK3588)

English | [中文](#fedora-适配脚本atk-dlrk3588)

This repository's UEFI firmware defaults to **Mainline Device Tree** mode out of the box. After installing **Fedora 45 (`aarch64`)**, run the scripts for your kernel version as needed.

All scripts support `status` to inspect state and `revert` to restore defaults (for example, `sudo ./linux-kernel-7.4/scripts/wifi-rtl8733bu.sh`).

## Linux 7.4 (Recommended)

| Script | Hardware | Purpose |
| --- | --- | --- |
| [`linux-kernel-7.4/scripts/emmc.sh`](linux-kernel-7.4/scripts/emmc.sh) | Onboard eMMC | Fix the GPT backup header warning after flashing UEFI firmware |
| [`linux-kernel-7.4/scripts/ethernet-rtl8211f.sh`](linux-kernel-7.4/scripts/ethernet-rtl8211f.sh) | 2*Gigabit Ethernet | Only needed for older firmware; current firmware works out of the box |
| [`linux-kernel-7.4/scripts/wifi-rtl8733bu.sh`](linux-kernel-7.4/scripts/wifi-rtl8733bu.sh) | Onboard Wi-Fi | Install the Linux 7.4 Wi-Fi driver, reduce log noise, and stabilize connection |
| [`linux-kernel-7.4/scripts/bluetooth-rtl8733bu.sh`](linux-kernel-7.4/scripts/bluetooth-rtl8733bu.sh) | Onboard Bluetooth | Install Bluetooth firmware and driver support for scanning and pairing |
| [`linux-kernel-7.4/scripts/usb-c-displayport.sh`](linux-kernel-7.4/scripts/usb-c-displayport.sh) | USB-C DisplayPort | Enable hot-plug detection and video format negotiation for Type-C display output |
| [`linux-kernel-7.4/scripts/audio-es8388.sh`](linux-kernel-7.4/scripts/audio-es8388.sh) | Analog Audio & Mic | Configure startup audio mixer and headphone jack detection for speaker, headphones, and mic |
| [`linux-kernel-7.4/scripts/gpu-mali-g610.sh`](linux-kernel-7.4/scripts/gpu-mali-g610.sh) | GPU & UI Performance | Enable GPU and system high-performance tuning for smoother desktop UI |

> The Ethernet and USB-C DisplayPort scripts require a reboot to take effect. Kernel patches used by these scripts live under [`linux-kernel-7.4/patches/`](linux-kernel-7.4/patches/).

## Linux 7.3

| Script | Hardware | Purpose |
| --- | --- | --- |
| [`linux-kernel-7.3/scripts/wifi-rtl8733bu.sh`](linux-kernel-7.3/scripts/wifi-rtl8733bu.sh) | Onboard Wi-Fi | Install the Linux 7.3 Wi-Fi driver using [`linux-kernel-7.3/patches/`](linux-kernel-7.3/patches/) |

## Common

| Script | Hardware | Purpose |
| --- | --- | --- |
| [`common/scripts/rk3588-ui-perf-tune.sh`](common/scripts/rk3588-ui-perf-tune.sh) | GPU / CPU / Desktop | General RK3588 UI performance tuning (`apply`, `status`, `revert`) |

---

# Fedora 适配脚本（ATK-DLRK3588）

[English](#fedora-setup-scripts-atk-dlrk3588) | 中文

本仓库 UEFI 固件已默认启用 **主线设备树（Mainline）** 模式，装完 **Fedora 45（`aarch64`）** 后直接按对应内核版本运行脚本即可完成硬件适配。

所有脚本均支持默认安装，以及加 `status` 查看状态、加 `revert` 恢复默认（例如 `sudo ./linux-kernel-7.4/scripts/wifi-rtl8733bu.sh`）。

## Linux 7.4（推荐）

| 脚本 | 对应硬件 | 作用 |
| --- | --- | --- |
| [`linux-kernel-7.4/scripts/emmc.sh`](linux-kernel-7.4/scripts/emmc.sh) | 板载存储 | 修复烧录固件后板载存储的分区表提示 |
| [`linux-kernel-7.4/scripts/ethernet-rtl8211f.sh`](linux-kernel-7.4/scripts/ethernet-rtl8211f.sh) | 2*千兆有线网口 | 仅旧版固件需要，新版固件已开箱即用 |
| [`linux-kernel-7.4/scripts/wifi-rtl8733bu.sh`](linux-kernel-7.4/scripts/wifi-rtl8733bu.sh) | 无线 Wi-Fi | 自动安装适配 7.4 内核的无线驱动，减少日志干扰并稳定连网 |
| [`linux-kernel-7.4/scripts/bluetooth-rtl8733bu.sh`](linux-kernel-7.4/scripts/bluetooth-rtl8733bu.sh) | 蓝牙 | 自动补齐蓝牙固件和驱动，让蓝牙正常搜索并连接设备 |
| [`linux-kernel-7.4/scripts/usb-c-displayport.sh`](linux-kernel-7.4/scripts/usb-c-displayport.sh) | Type-C 视频输出 | 补齐热插拔识别与画面格式协商，让 Type-C 正常亮屏输出 |
| [`linux-kernel-7.4/scripts/audio-es8388.sh`](linux-kernel-7.4/scripts/audio-es8388.sh) | 模拟音频与麦克风 | 开机自动初始化混音器与耳机插入检测，让外放、耳机和麦克风正常工作 |
| [`linux-kernel-7.4/scripts/gpu-mali-g610.sh`](linux-kernel-7.4/scripts/gpu-mali-g610.sh) | 显卡与桌面性能 | 开启显卡和系统高性能模式，提升桌面滑动与动画流畅度 |

> 有线网口和 Type-C 视频输出脚本执行完后需重启生效。脚本自动使用的驱动补丁位于 [`linux-kernel-7.4/patches/`](linux-kernel-7.4/patches/)。

## Linux 7.3

| 脚本 | 对应硬件 | 作用 |
| --- | --- | --- |
| [`linux-kernel-7.3/scripts/wifi-rtl8733bu.sh`](linux-kernel-7.3/scripts/wifi-rtl8733bu.sh) | 无线 Wi-Fi | 使用 [`linux-kernel-7.3/patches/`](linux-kernel-7.3/patches/) 自动安装适配 7.3 内核的无线驱动 |

## 通用脚本

| 脚本 | 对应硬件 | 作用 |
| --- | --- | --- |
| [`common/scripts/rk3588-ui-perf-tune.sh`](common/scripts/rk3588-ui-perf-tune.sh) | 显卡 / CPU / 桌面 | 通用 RK3588 桌面性能调优脚本（支持 `apply`、`status`、`revert`） |
