# EDK2 UEFI Firmware for Alientek ATK-DLRK3588

English | [中文](#正点原子-atk-dlrk3588-edk2-uefi-固件)

<p align="center">
  <img src="docs/images/atk-dlrk3588.png" width="520" alt="Alientek ATK-DLRK3588B Development Board" />
</p>

This repository is a fork of [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588), adapted specifically for the **Alientek ATK-DLRK3588** development board, model ATK-DLRK3588B V1.2 based on Rockchip RK3588.

The firmware defaults to **Mainline Device Tree** mode out of the box for generic upstream Linux distributions such as Fedora; `Vendor` DTB and `ACPI` remain embedded and selectable in UEFI Setup.

## Kernel Selection

We strongly recommend **Linux 7.4 mainline**, which offers the best overall hardware support on this board—especially for the Mali-G610 GPU driver and display output. By comparison, Linux 7.3 caps HDMI output at 4K@30Hz, whereas Linux 7.4 reliably reaches 4K@60Hz, 2K@120Hz, and 2K@144Hz on both HDMI and USB-C DP with noticeably smoother desktop rendering.

## Peripheral Support

Tested on **Fedora 45 aarch64**, Linux 7.3 / 7.4 mainline, with the built-in `rk3588-alientek-dlrk3588` Mainline DTB.

| Device | Status | Notes |
| --- | :---: | --- |
| RK3588 CPU / SoC | 🟢 | Works normally |
| RK806 PMIC, RK8602 / RK8603 regulators | 🟢 | Works normally |
| eMMC | 🟢 | Works normally |
| SD card | 🟢 | Works normally |
| PCIe 3.0 x4 M.2 NVMe | 🟢 | Works normally |
| Mali-G610 GPU | 🟢 | Works normally |
| HDMI0 / HDMI1 | 🟢 | Works normally |
| 2*USB Type-A | 🟢 | Works normally |
| AT8563T RTC | 🟢 | Works normally |
| Debug UART2 | 🟢 | Works normally |
| I2C0–I2C7, SPI2, SARADC & potentiometer | 🟢 | Works normally |
| 2*Gigabit Ethernet | 🟢 | Works normally |
| PWM3 12V cooling fan | 🟢 | Works normally |
| Onboard buttons & status LED | 🟢 | Works normally |
| 2*USB Type-C | 🟡 | DP audio and simultaneous 2*DP output not supported; OTG device mode untested; DP video output requires kernel modification, see [script](docs/fedora/linux-kernel-7.4/scripts/usb-c-displayport.sh) |
| ES8388 analog audio & mic | 🟡 | Does not work out of the box; requires running the [init script](docs/fedora/linux-kernel-7.4/scripts/audio-es8388.sh) |
| Onboard RTL8733BU Wi-Fi / Bluetooth | 🟡 | Does not work out of the box; both Wi-Fi and Bluetooth require kernel modification: [Wi-Fi](docs/fedora/linux-kernel-7.4/scripts/wifi-rtl8733bu.sh), [Bluetooth](docs/fedora/linux-kernel-7.4/scripts/bluetooth-rtl8733bu.sh), [7.3 Wi-Fi](docs/fedora/linux-kernel-7.3/scripts/wifi-rtl8733bu.sh) |
| VPU / RGA | 🟡 | Multi-core not supported; hardware encode/decode untested |
| M.2 E-Key PCIe Wi-Fi / BT | 🔴 | Untested |
| M.2 Key-B 5G Module & Nano SIM | 🔴 | Untested |
| SATA 3.0 | 🔴 | Untested |
| RS232 | 🔴 | Untested |
| RS485 | 🔴 | Untested |
| CAN1 | 🔴 | Untested |
| HDMI RX | 🔴 | Untested |
| NPU | 🔴 | Untested |
| MIPI DSI panel & GT911 touch | 🔴 | Untested |
| MIPI CSI camera | 🔴 | Untested |
| SH3001 IMU | 🔴 | Untested |

## Video Output Interfaces

| Interface | Linux Name | Hardware Limit | Mainline Verified Limit | Audio | Hot-Plug |
| --- | --- | --- | --- | :---: | :---: |
| HDMI 0 | `HDMI-A-1` | HDMI 2.1, 8K@60 / 4K@120 | Up to **4K@60 / 2K@120 / 2K@144** | Supported | Supported |
| HDMI 1 | `HDMI-A-2` | HDMI 2.1, 8K@60 / 4K@120 | Up to **4K@60 / 2K@120 / 2K@144** | Supported | Supported |
| USB Type-C0 DP | `DP-1` | DP 1.4, 8K@30 / 4K@120 | Up to **4K@60 / 2K@120 / 2K@144** | Not supported | Supported |
| USB Type-C1 DP | `DP-2` | DP 1.4, 8K@30 / 4K@120 | Up to **4K@60 / 2K@120 / 2K@144** | Not supported | Supported |
| MIPI DSI0 / DSI1 | — | Up to 4K@60 / 2048×1536@60 | Untested | Not supported | Not supported |

- **Simultaneous displays**: Supports up to **3 simultaneous independent displays** by default—both HDMI ports plus either USB Type-C DP port. Both Type-C DP ports share one display channel by default and cannot output simultaneously.
- **Hot-plug support**: All 4 external video ports support hot-plugging; MIPI DSI does not.
- **Mainline resolution limit**: Mainline Linux does not yet support HDMI 2.1 FRL or DSC compression, capping external display output at 4K@60, 2K@120, or 2K@144.

## USB Interfaces

| Port | Max Speed | Debug | Data Transfer | OTG | DP | Flashing |
| --- | --- | :---: | :---: | :---: | :---: | :---: |
| USB-UART | 1500000 baud | Supported | Not supported | Not supported | Not supported | Not supported |
| USB Type-C0 | 5 Gbps | Not supported | Supported | Supported | Supported | Supported |
| USB Type-C1 | 5 Gbps | Not supported | Supported | Supported | Supported | Not supported |
| 2*USB Type-A | 480 Mbps shared | Not supported | Supported | Not supported | Not supported | Not supported |

- **Video + USB 3.0 coexistence**: With a direct USB-C to DP cable or monitor, all high-speed lanes carry video and USB falls back to USB 2.0; with a multi-function USB-C hub or dock, DP video and 5 Gbps USB 3.0 data work simultaneously.
- **Power supply**: None of the three USB-C ports power the mainboard; use the DC 12V barrel jack.

## Known Issues

1. **USB-C DisplayPort black screen after hot-plugging from HDMI or selecting non-divisible pixel clocks**
   - **Cause**: On mainline Linux, `dclk_vop2` on `VP2` cannot dynamically retune `V0PLL` and can only divide fixed parent clocks `GPLL = 1188 MHz` and `CPLL = 1500 MHz`. If a Wayland compositor such as `niri` applies an HDMI/EDID mode whose pixel clock is not an integer divisor of `GPLL` or `CPLL`, such as native 2K@120Hz `497.75 MHz`, or carries over an override by monitor name after switching from HDMI to DP, `dclk_vop2` falls back to a mismatched clock like `396 MHz` with −20.4% error and the monitor shows a black screen.
   - **Workaround**: Configure compositor outputs **by connector name** rather than monitor model so HDMI and DP do not share runtime mode overrides. Use exact divisible clocks on `DP-1` and `DP-2`—such as standard CEA `3840x2160@60Hz` at `594 MHz = GPLL/2`, or custom `500.00 MHz = CPLL/3` 2K@120Hz `modeline 500.00 2560 2608 2640 2720 1440 1443 1448 1532 +hsync -vsync`—while keeping native EDID modes on `HDMI-A-1` and `HDMI-A-2`.
2. **USB-C DisplayPort audio not yet supported**: Mainline `dw-dp` currently outputs video only; use HDMI audio or onboard ES8388 analog audio instead.
3. **2\*DP simultaneous output**: In the default mainline DTS, `DP0` and `DP1` share `VP2` and cannot output two independent displays at the same time; maximum is 3 displays using `HDMI0`, `HDMI1`, and one DP port.
4. **`TYPE-C0` connected to a host PC during boot**: EDK2 UEFI enables 5V VBUS on `TYPE-C0` and `TYPE-C1` unconditionally without negotiation; unplug any host-PC OTG or flashing cable from `TYPE-C0` before normal boot. Monitors, hubs, and USB drives can stay plugged in.
5. **High-polling-rate USB keyboards in UEFI / GRUB**: Some 8 kHz gaming keyboards do not respond in UEFI/GRUB; use UART2 at `1500000 8N1` or a standard 125–1000 Hz keyboard for pre-boot menus.

## Fedora Setup Scripts

See [`docs/fedora/README.md`](docs/fedora/README.md) for board-specific automation scripts and kernel patches organized by kernel version.

## Build & Usage

```bash
CROSS_COMPILE=aarch64-linux-gnu- ./build.sh -d atk-dlrk3588 -r RELEASE
```

- Output image: `RK3588_NOR_FLASH.img`. Flash to onboard **eMMC** or an **SD card**, as ATK-DLRK3588 has no SPI NOR flash.
- **Default mode**: `Config Table Mode = Device Tree` and `Compatibility Mode = Mainline` are enabled by default. For mainline kernels older than 6.15, enable `Force UEFI GOP Display` in UEFI Setup.
- **Boot notes**: Unplug the USB Type-C0 OTG cable before normal Linux boot; if a high-polling-rate USB keyboard does not respond in UEFI/GRUB, use UART2 at `1500000 8N1`.

---

# 正点原子 ATK-DLRK3588 EDK2 UEFI 固件

[English](#edk2-uefi-firmware-for-alientek-atk-dlrk3588) | 中文

本项目 fork 自 [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588)，针对 **正点原子 ATK-DLRK3588** 开发板适配。

固件默认启用 **Mainline 主线设备树**模式，可直接引导 Fedora 等主线 Linux 发行版；同时保留 `Vendor` 设备树与 `ACPI`，可在 UEFI Setup 中按需切换。

## 内核选择

强烈推荐使用 **Linux 7.4 主线内核**，它是当前这块开发板综合支持最完善的版本，尤其是 Mali-G610 GPU 驱动与显示输出表现明显更成熟。相比之下，Linux 7.3 的 HDMI 输出最高仅能跑到 4K@30Hz，而升级到 Linux 7.4 后 HDMI 与 USB-C DP 均可稳定输出 4K@60Hz、2K@120Hz 或 2K@144Hz，桌面渲染与整体流畅度也显著更好。

## 外设支持情况

基于 **Fedora 45 aarch64**、Linux 7.3 / 7.4 主线内核与内置 `rk3588-alientek-dlrk3588` 主线设备树实测。

| 外设 | 状态 | 说明 |
| --- | :---: | --- |
| RK3588 CPU | 🟢 | 正常使用 |
| RK806 PMIC、RK8602 / RK8603 调压器 | 🟢 | 正常使用 |
| eMMC | 🟢 | 正常使用 |
| SD 卡 | 🟢 | 正常使用 |
| PCIe 3.0 x4 M.2 NVMe | 🟢 | 正常使用 |
| Mali-G610 GPU | 🟢 | 正常使用 |
| HDMI0 / HDMI1 | 🟢 | 正常使用 |
| 2*USB Type-A | 🟢 | 正常使用 |
| AT8563T RTC | 🟢 | 正常使用 |
| 调试串口 UART2 | 🟢 | 正常使用 |
| I2C0–I2C7、SPI2、SARADC 与电位器 | 🟢 | 正常使用 |
| 2*千兆以太网 | 🟢 | 正常使用 |
| PWM3 12V 散热风扇 | 🟢 | 正常使用 |
| 板载按键与状态 LED | 🟢 | 正常使用 |
| 2*USB Type-C | 🟡 | 不支持 DP 音频输出、2*DP 同时异显；OTG 从设备模式未测试；DP 视频输出需修改内核，见 [脚本](docs/fedora/linux-kernel-7.4/scripts/usb-c-displayport.sh) |
| ES8388 模拟音频与麦克风 | 🟡 | 不支持开箱即用，需运行 [初始化脚本](docs/fedora/linux-kernel-7.4/scripts/audio-es8388.sh) 后方可使用 |
| 板载 RTL8733BU 无线与蓝牙 | 🟡 | 不支持开箱即用，Wi-Fi 与蓝牙均需修改内核：[Wi-Fi](docs/fedora/linux-kernel-7.4/scripts/wifi-rtl8733bu.sh)、[蓝牙](docs/fedora/linux-kernel-7.4/scripts/bluetooth-rtl8733bu.sh)、[7.3 Wi-Fi](docs/fedora/linux-kernel-7.3/scripts/wifi-rtl8733bu.sh) |
| VPU / RGA | 🟡 | 不支持多核，硬件编解码未测试 |
| M.2 E-Key PCIe Wi-Fi / 蓝牙 | 🔴 | 未测试 |
| M.2 Key-B 5G 模组与 Nano SIM | 🔴 | 未测试 |
| SATA 3.0 | 🔴 | 未测试 |
| RS232 | 🔴 | 未测试 |
| RS485 | 🔴 | 未测试 |
| CAN1 | 🔴 | 未测试 |
| HDMI RX | 🔴 | 未测试 |
| NPU | 🔴 | 未测试 |
| MIPI DSI 显示屏与 GT911 触摸 | 🔴 | 未测试 |
| MIPI CSI 摄像头 | 🔴 | 未测试 |
| SH3001 六轴 IMU | 🔴 | 未测试 |

## 视频输出接口

| 接口 | Linux 接口名 | 硬件上限 | 主线实测上限 | 音频 | 热插拔 |
| --- | --- | --- | --- | :---: | :---: |
| HDMI 0 | `HDMI-A-1` | HDMI 2.1，8K@60 / 4K@120 | **4K@60 / 2K@120 / 2K@144** | 支持 | 支持 |
| HDMI 1 | `HDMI-A-2` | HDMI 2.1，8K@60 / 4K@120 | **4K@60 / 2K@120 / 2K@144** | 支持 | 支持 |
| USB Type-C0 DP | `DP-1` | DP 1.4，8K@30 / 4K@120 | **4K@60 / 2K@120 / 2K@144** | 暂不支持 | 支持 |
| USB Type-C1 DP | `DP-2` | DP 1.4，8K@30 / 4K@120 | **4K@60 / 2K@120 / 2K@144** | 暂不支持 | 支持 |
| MIPI DSI0 / DSI1 | — | 最高 4K@60 / 2048×1536@60 | 未测试 | 不支持 | 不支持 |

**同时输出数量**：默认支持最多 **3 屏同时独立输出**，即两路 HDMI 加上任意一路 Type-C DP；两路 Type-C DP 默认共享同一显示通道，无法同时独立输出。

**热插拔支持**：全部 4 个外部显示口均支持热插拔，MIPI DSI 不支持热插拔。

**主线分辨率限制**：当前主线内核暂不支持 HDMI 2.1 FRL 与 DSC 压缩，外部显示输出最高支持 4K@60、2K@120 或 2K@144。

## USB 接口

| 接口 | 速率上限 | 调试 | 数据传输 | OTG | DP | 固件烧录 |
| --- | --- | :---: | :---: | :---: | :---: | :---: |
| USB-UART | 1500000 波特率 | 支持 | 不支持 | 不支持 | 不支持 | 不支持 |
| USB Type-C0 | 5 Gbps | 不支持 | 支持 | 支持 | 支持 | 支持 |
| USB Type-C1 | 5 Gbps | 不支持 | 支持 | 支持 | 支持 | 不支持 |
| 2*USB Type-A | 480 Mbps 共享 | 不支持 | 支持 | 不支持 | 不支持 | 不支持 |

**视频与 USB 3.0 共存**：直连 Type-C 转 DP 显示器时，高速通道全部用于视频，USB 回退为 USB 2.0 速率；连接带 USB 3.0 的多功能扩展坞时，可同时输出 DP 视频与 5 Gbps USB 3.0 数据。

**供电说明**：三个 USB-C 口均不支持给主板供电，主板需通过 DC 12V 电源口供电。

## 编译与使用

```bash
CROSS_COMPILE=aarch64-linux-gnu- ./build.sh -d atk-dlrk3588 -r RELEASE
```

- 编译得到 `RK3588_NOR_FLASH.img`，可烧录至板载 **eMMC** 或 **SD 卡** 中使用。
- 默认开启 `Config Table Mode = Device Tree` 与 `Compatibility Mode = Mainline`；若引导低于 6.15 的主线内核，请在 UEFI Setup 中开启 `Force UEFI GOP Display`。

## 已知问题

1. **从 HDMI 热插拔切换到 USB-C DP 屏幕黑屏**
   - **原因**：主线内核下驱动 `DP0`/`DP1` 的 `VP2` 时钟 `dclk_vop2` 无法动态调频 `V0PLL`，只能对固定父时钟 `GPLL = 1188 MHz` 和 `CPLL = 1500 MHz` 作整数分频。若 Wayland 合成器如 `niri` 将无法整除的 HDMI/EDID 模式，例如原生 2K@120Hz 的 `497.75 MHz`，或拔掉 HDMI 改插 DP 时按显示器型号沿用的临时模式应用到 `DP-1`/`DP-2`，`dclk_vop2` 会大幅退频至如 `396 MHz`、偏频 −20.4%，导致显示器无法同步而黑屏。
   - **规避方法**：在桌面配置中**按接口名**分别配置 `DP-1`/`DP-2` 与 `HDMI-A-1`/`HDMI-A-2`，避免按显示器型号共享模式覆盖；`DP-1`/`DP-2` 使用能被 `GPLL`/`CPLL` 整除的精确模式，如标准 CEA `3840x2160@60Hz` 对应 `594 MHz = GPLL/2`，或自定义 `500.00 MHz = CPLL/3` 的 2K@120Hz `modeline 500.00 2560 2608 2640 2720 1440 1443 1448 1532 +hsync -vsync`，而 `HDMI-A-1`/`HDMI-A-2` 直接使用显示器原生 EDID 模式即可。
2. **USB-C DisplayPort 暂不支持音频输出**：主线 `dw-dp` 目前仅支持视频输出，音频请使用 HDMI 音频或主板 ES8388 模拟音频。
3. **2\*DP 无法同时独立输出**：当前主线 DTS 中 `DP0` 与 `DP1` 共享 `VP2`，默认最多 3 屏同时异显，即 `HDMI0`、`HDMI1` 与任选一路 DP。
4. **正常启动 Linux 前需要拔掉连接主机的 Type-C0 OTG 线**：EDK2 UEFI 阶段未做角色协商而会强制对外输出 5V VBUS，正常开机前请拔掉连接主机电脑的 OTG 或烧录线；接显示器、扩展坞或 U 盘则无需拔除。
5. **高回报率 USB 键盘在 UEFI / GRUB 下无响应**：部分 8 kHz 电竞键盘在预启动菜单无法输入，请改用 `1500000 8N1` 的 UART2 调试串口或普通 125–1000 Hz 键盘操作。

## Fedora 适配脚本

按内核版本整理的适配脚本与驱动补丁见 [`patch/fedora/`](pathc/fedora/)。
