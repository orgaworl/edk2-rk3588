# EDK2 UEFI Firmware for Alientek ATK-DLRK3588

English | [中文](#正点原子-atk-dlrk3588-edk2-uefi-固件)

This repository is a fork of [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588), adapted specifically for the **Alientek ATK-DLRK3588** (Rockchip RK3588) development board.

The firmware defaults to **Device Tree (`Mainline`)** mode out of the box for generic upstream Linux distributions such as Fedora; `Vendor` DTB and `ACPI` remain embedded and selectable in UEFI Setup.

## Peripheral Support (Mainline Linux / Fedora)

Tested on **Fedora 45 (aarch64, Linux 7.3 / 7.4 mainline)** with the built-in `rk3588-alientek-dlrk3588` Mainline DTB.

| Device | Status | Notes |
| --- | :---: | --- |
| RK3588 CPU / SoC | 🟢 | Works normally |
| RK806 PMIC, RK8602 / RK8603 regulators | 🟢 | Works normally |
| eMMC | 🟢 | Works normally |
| SD card | 🟢 | Works normally |
| PCIe 3.0 x4 M.2 NVMe | 🟢 | Works normally |
| Mali-G610 GPU (`panthor`) | 🟢 | Works normally |
| HDMI0 / HDMI1 output | 🟢 | Works normally |
| HDMI audio | 🟢 | Works normally |
| HYM8563 RTC | 🟢 | Works normally |
| UART2 / UART3 | 🟢 | Works normally |
| I2C0–I2C7, SPI2 (PMIC) | 🟢 | Works normally |
| Dual Gigabit Ethernet (RTL8211F) | 🟡 | Partial: requires blacklisting `realtek` to use `Generic PHY`; `end1` verified at 1 Gbps, `end0` untested ([guide](docs/fedora/common/ethernet-rtl8211f.md)) |
| USB 2.0 / 3.0 Host & USB-C OTG | 🟡 | Partial: USB Host storage, hubs and HID work; Type-C OTG/orientation & FUSB302 incomplete |
| RTL8733BU Wi-Fi | 🟡 | Partial: requires out-of-tree DKMS driver, verified on Linux 7.3 / 7.4 ([7.4 guide](docs/fedora/linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md), [7.3 guide](docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md)) |
| VPU / RGA | 🟡 | Partial: single-core instances register, multi-core ignored by mainline, codecs untested |
| USB-C DisplayPort (DP0 / DP1) | 🟡 | Partial: requires mainline DTS + `dw-dp` Type-C OOB HPD DKMS patch; DP-2 4K EDID verified ([guide](docs/fedora/linux-kernel-7.4/usb-c-displayport.md)) |
| Bluetooth (`hci0`) | 🟡 | Partial: requires `rtl8723fu` firmware + `btrtl` DKMS patch; Classic & BLE verified on Linux 7.4 ([guide](docs/fedora/linux-kernel-7.4/usb-c-displayport.md)) |
| PCIe 2.1 x1 | 🟡 | Untested |
| SATA 3.0 | 🟡 | Untested |
| ES8388 analog audio | 🟡 | Untested |
| PWM3 cooling fan | 🟡 | Untested |
| Status LED & ADC keys | 🟡 | Untested |
| CAN1 (`can0`) | 🟡 | Untested |
| HDMI RX | 🟡 | Untested |
| NPU (`rocket`) | 🟡 | Untested |
| GT911 touchscreen | 🟡 | Untested |
| MIPI DSI panel | 🟡 | Untested |
| MIPI CSI / IMX415 camera | 🟡 | Untested |
| SH3001 IMU | 🟡 | Untested |

## Fedora Documentation

See [`docs/fedora/README.md`](docs/fedora/README.md) for board-specific guides organized by kernel version:

- Common board fixes: [`docs/fedora/common/board-fixes.md`](docs/fedora/common/board-fixes.md)
- RTL8211F Ethernet: [`docs/fedora/common/ethernet-rtl8211f.md`](docs/fedora/common/ethernet-rtl8211f.md)
- GPU/CPU UI tuning: [`docs/fedora/common/ui-performance-tuning.md`](docs/fedora/common/ui-performance-tuning.md) ([script](docs/fedora/common/scripts/rk3588-ui-perf-tune.sh))
- Linux 7.3: [`docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md`](docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md)
- Linux 7.4: [`docs/fedora/linux-kernel-7.4/README.md`](docs/fedora/linux-kernel-7.4/README.md), [`docs/fedora/linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md`](docs/fedora/linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md)

## Build & Usage

```bash
CROSS_COMPILE=aarch64-linux-gnu- ./build.sh -d atk-dlrk3588 -r RELEASE
```

- Output image: `RK3588_NOR_FLASH.img`. Flash to onboard **eMMC** or an **SD card** (ATK-DLRK3588 has no SPI NOR flash).
- **Default mode**: `Config Table Mode = Device Tree` and `Compatibility Mode = Mainline` are enabled by default. For mainline kernels older than 6.15, enable `Force UEFI GOP Display` in UEFI Setup.
- **Notes**: Unplug the USB Type-C0 OTG cable before normal Linux boot; if a high-polling-rate USB keyboard does not respond in UEFI/GRUB, use UART2 (`1500000 8N1`).

---

# 正点原子 ATK-DLRK3588 EDK2 UEFI 固件

[English](#edk2-uefi-firmware-for-alientek-atk-dlrk3588) | 中文

本项目 fork 自 [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588)，专门针对 **正点原子 ATK-DLRK3588**（Rockchip RK3588）开发板适配。

固件开箱即默认启用 **Device Tree（`Mainline` 主线内核）** 模式，可直接引导 Fedora 等主线 Linux 发行版；同时保留 `Vendor` 设备树与 `ACPI`，可在 UEFI Setup 中按需切换。

## 外设支持情况（主线 Linux / Fedora）

基于 **Fedora 45（aarch64，Linux 7.3 / 7.4 主线内核）** 与内置 `rk3588-alientek-dlrk3588` 主线设备树实测。

| 外设 | 状态 | 说明 |
| --- | :---: | --- |
| RK3588 CPU / SoC | 🟢 | 正常使用 |
| RK806 PMIC、RK8602 / RK8603 调压器 | 🟢 | 正常使用 |
| eMMC | 🟢 | 正常使用 |
| SD 卡 | 🟢 | 正常使用 |
| PCIe 3.0 x4 M.2 NVMe | 🟢 | 正常使用 |
| Mali-G610 GPU（`panthor`） | 🟢 | 正常使用 |
| HDMI0 / HDMI1 输出 | 🟢 | 正常使用 |
| HDMI 音频 | 🟢 | 正常使用 |
| HYM8563 RTC | 🟢 | 正常使用 |
| UART2 / UART3 | 🟢 | 正常使用 |
| I2C0–I2C7、SPI2（PMIC） | 🟢 | 正常使用 |
| 双千兆以太网（RTL8211F） | 🟡 | 部分：需屏蔽 `realtek` 模块改用 `Generic PHY`；`end1` 千兆正常，`end0` 未测试（[文档](docs/fedora/common/ethernet-rtl8211f.md)） |
| USB 2.0 / 3.0 Host 与 USB-C OTG | 🟡 | 部分：USB Host 存储、Hub、键鼠正常；Type-C OTG/正反插与 FUSB302 未完整支持 |
| RTL8733BU Wi-Fi | 🟡 | 部分：需编译 out-of-tree DKMS 驱动，已在 Linux 7.3 / 7.4 验证联网（[7.4 文档](docs/fedora/linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md)、[7.3 文档](docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md)） |
| VPU / RGA | 🟡 | 部分：单核实例已注册，多核被主线忽略，编解码未测试 |
| USB-C DisplayPort（DP0 / DP1） | 🟡 | 部分：需配合主线 DTS 与 `dw-dp` Type-C OOB HPD DKMS 补丁，DP-2 已识别 4K EDID（[文档](docs/fedora/linux-kernel-7.4/usb-c-displayport.md)） |
| Bluetooth（`hci0`） | 🟡 | 部分：需安装 `rtl8723fu` 固件与 `btrtl` DKMS 补丁，Linux 7.4 下经典蓝牙与 BLE 已验证（[文档](docs/fedora/linux-kernel-7.4/usb-c-displayport.md)） |
| PCIe 2.1 x1 | 🟡 | 未测试 |
| SATA 3.0 | 🟡 | 未测试 |
| ES8388 模拟音频 | 🟡 | 未测试 |
| PWM3 散热风扇 | 🟡 | 未测试 |
| 状态 LED 与 ADC 按键 | 🟡 | 未测试 |
| CAN1（`can0`） | 🟡 | 未测试 |
| HDMI RX | 🟡 | 未测试 |
| NPU（`rocket`） | 🟡 | 未测试 |
| GT911 触摸 | 🟡 | 未测试 |
| MIPI DSI 显示屏 | 🟡 | 未测试 |
| MIPI CSI / IMX415 摄像头 | 🟡 | 未测试 |
| SH3001 IMU | 🟡 | 未测试 |

## Fedora 适配文档

按内核版本整理的适配文档索引见 [`docs/fedora/README.md`](docs/fedora/README.md)：

- 通用板级修复：[`docs/fedora/common/board-fixes.md`](docs/fedora/common/board-fixes.md)
- 网口 RTL8211F：[`docs/fedora/common/ethernet-rtl8211f.md`](docs/fedora/common/ethernet-rtl8211f.md)
- GPU/CPU UI 性能调优：[`docs/fedora/common/ui-performance-tuning.md`](docs/fedora/common/ui-performance-tuning.md)（[调优脚本](docs/fedora/common/scripts/rk3588-ui-perf-tune.sh)）
- Linux 7.3：[`docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md`](docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md)
- Linux 7.4：[`docs/fedora/linux-kernel-7.4/README.md`](docs/fedora/linux-kernel-7.4/README.md)、[`docs/fedora/linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md`](docs/fedora/linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md)

## 编译与使用

```bash
CROSS_COMPILE=aarch64-linux-gnu- ./build.sh -d atk-dlrk3588 -r RELEASE
```

- 编译产物为 `RK3588_NOR_FLASH.img`，可烧录至板载 **eMMC** 或 **SD 卡**（ATK-DLRK3588 无板载 SPI NOR Flash）。
- **默认模式**：已默认开启 `Config Table Mode = Device Tree` 与 `Compatibility Mode = Mainline`；若引导低于 6.15 的主线内核，请在 UEFI Setup 中开启 `Force UEFI GOP Display`。
- **注意**：正常启动 Linux 前请拔掉连接主机的 Type-C0 OTG 线；高回报率 USB 键盘在 UEFI/GRUB 无响应时请通过 UART2 串口（`1500000 8N1`）操作。
