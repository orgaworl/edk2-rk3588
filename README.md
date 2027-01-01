# EDK2 UEFI Firmware for Alientek ATK-DLRK3588

English | [中文](#正点原子-atk-dlrk3588-edk2-uefi-固件)

<p align="center">
  <img src="docs/images/atk-dlrk3588.png" width="520" alt="Alientek ATK-DLRK3588B Development Board" />
</p>

This repository is a fork of [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588), adapted specifically for the **Alientek ATK-DLRK3588** (ATK-DLRK3588B V1.2, Rockchip RK3588) development board.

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
| Mali-G610 GPU | 🟢 | Works normally |
| HDMI0 / HDMI1 | 🟢 | Works normally |
| 2*USB Type-A (CH334R USB 2.0 Hub) | 🟢 | Works normally |
| AT8563T RTC | 🟢 | Works normally |
| Debug UART2 (CH343G Type-C) | 🟢 | Works normally |
| I2C0–I2C7, SPI2, SARADC & potentiometer | 🟢 | Works normally |
| 2*Gigabit Ethernet (YT8531C / RTL8211F) | 🟢 | Works normally |
| 2*USB Type-C | 🟡 | DP audio and simultaneous 2*DP output not supported; OTG device mode untested; DP video output requires kernel modification ([guide](docs/fedora/linux-kernel-7.4/usb-c-displayport.md)) |
| ES8388 analog audio (speaker / headphone / mic) | 🟡 | Does not work out of the box; requires running the init script ([script](docs/fedora/linux-kernel-7.4/scripts/audio-es8388.sh)) |
| Onboard RTL8733BU module (Wi-Fi / Bluetooth) | 🟡 | Does not work out of the box; both Wi-Fi and Bluetooth require kernel modification ([7.4 guide](docs/fedora/linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md), [7.3 guide](docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md)) |
| VPU / RGA | 🟡 | Multi-core not supported; hardware encode/decode untested |
| M.2 E-Key PCIe Wi-Fi / BT | 🟡 | Untested |
| M.2 Key-B 5G Module & Nano SIM | 🟡 | Untested |
| SATA 3.0 | 🟡 | Untested |
| RS232 | 🟡 | Untested |
| RS485 | 🟡 | Untested |
| CAN1 | 🟡 | Untested |
| PWM3 12V cooling fan | 🟡 | Untested |
| Status LED & ADC keys | 🟡 | Untested |
| HDMI RX | 🟡 | Untested |
| NPU | 🟡 | Untested |
| MIPI DSI panel & GT911 touch | 🟡 | Untested |
| MIPI CSI camera | 🟡 | Untested |
| SH3001 IMU | 🟡 | Untested |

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

1. **USB-C DisplayPort (`DP-1` / `DP-2`) black screen after hot-plugging from HDMI or selecting non-divisible pixel clocks**
   - **Cause**: On mainline Linux, `dclk_vop2` (driving `DP0`/`DP1` on `VP2`) cannot dynamically retune `V0PLL` and can only divide fixed parent clocks (`GPLL = 1188 MHz`, `CPLL = 1500 MHz`). If a Wayland compositor (e.g., `niri`) applies an HDMI/EDID mode whose pixel clock is not an integer divisor of `GPLL`/`CPLL` (such as native 2K@120Hz `497.75 MHz`, or a runtime override carried over by monitor name after unplugging HDMI and plugging in DP), `dclk_vop2` falls back to a mismatched clock (e.g., `396 MHz`, −20.4% error) and the monitor fails to sync (black screen).
   - **Workaround**: Configure compositor outputs **by connector name** rather than monitor model so HDMI and DP do not share runtime mode overrides. Use exact divisible clocks on `DP-1`/`DP-2`—such as standard CEA `3840x2160@60Hz` (`594 MHz = GPLL/2`) or a custom `500.00 MHz = CPLL/3` 2K@120Hz modeline (`modeline 500.00 2560 2608 2640 2720 1440 1443 1448 1532 +hsync -vsync`)—while keeping native EDID modes on `HDMI-A-1`/`HDMI-A-2`.
2. **USB-C DisplayPort audio not yet supported**: Mainline `dw-dp` currently outputs video only; use HDMI audio or onboard ES8388 analog audio instead.
3. **2\*DP simultaneous output**: In the default mainline DTS, `DP0` and `DP1` share `VP2` and cannot output two independent displays at the same time (3-display max: `HDMI0` + `HDMI1` + one DP).
4. **`TYPE-C0` connected to a host PC during boot**: EDK2 UEFI enables 5V VBUS on `TYPE-C0`/`TYPE-C1` unconditionally without FUSB302 negotiation; unplug any host-PC OTG/flashing cable from `TYPE-C0` before normal boot (monitors, hubs, and USB drives can stay plugged in).
5. **High-polling-rate USB keyboards in UEFI / GRUB**: Some 8 kHz gaming keyboards do not respond in UEFI/GRUB; use UART2 (`1500000 8N1`) or a standard 125–1000 Hz keyboard for pre-boot menus.

## Fedora Documentation

See [`docs/fedora/README.md`](docs/fedora/README.md) for board-specific guides and automation scripts organized by kernel version:

- Common board fixes: [`docs/fedora/common/board-fixes.md`](docs/fedora/common/board-fixes.md)
- GPU/CPU UI tuning: [`docs/fedora/common/ui-performance-tuning.md`](docs/fedora/common/ui-performance-tuning.md) ([script](docs/fedora/common/scripts/rk3588-ui-perf-tune.sh))
- Linux 7.3: [`docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md`](docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md)
- Linux 7.4: [`docs/fedora/linux-kernel-7.4/README.md`](docs/fedora/linux-kernel-7.4/README.md)

## Build & Usage

```bash
CROSS_COMPILE=aarch64-linux-gnu- ./build.sh -d atk-dlrk3588 -r RELEASE
```

- Output image: `RK3588_NOR_FLASH.img`. Flash to onboard **eMMC** or an **SD card** (ATK-DLRK3588 has no SPI NOR flash).
- **Default mode**: `Config Table Mode = Device Tree` and `Compatibility Mode = Mainline` are enabled by default. For mainline kernels older than 6.15, enable `Force UEFI GOP Display` in UEFI Setup.
- **Hardware notes**: The two USB Type-A ports (`J6`/`J7`) are USB 2.0 only via the CH334R hub; external USB 3.0 is provided by the two USB Type-C ports (`J16`/`J17`), while `ComboPhy2` (`usb_host2_xhci`) feeds the M.2 Key-B 5G slot (`U8`, USB-only, wired to Nano SIM `J8`). RS232 (`COM1`) and RS485 (`JP4`) share `UART3` via jumper `JP6`.
- **Boot notes**: Unplug the USB Type-C0 OTG cable before normal Linux boot; if a high-polling-rate USB keyboard does not respond in UEFI/GRUB, use UART2 (`1500000 8N1`).

---

# 正点原子 ATK-DLRK3588 EDK2 UEFI 固件

[English](#edk2-uefi-firmware-for-alientek-atk-dlrk3588) | 中文

本项目 fork 自 [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588)，针对 **正点原子 ATK-DLRK3588** 开发板适配。

固件默认启用 **Device Tree（`Mainline` 主线内核）** 模式，可直接引导 Fedora 等主线 Linux 发行版；同时保留 `Vendor` 设备树与 `ACPI`，可在 UEFI Setup 中按需切换。

## 外设支持情况（主线 Linux / Fedora）

基于 **Fedora 45（aarch64，Linux 7.3 / 7.4 主线内核）** 与内置 `rk3588-alientek-dlrk3588` 主线设备树实测。

| 外设 | 状态 | 说明 |
| --- | :---: | --- |
| RK3588 CPU | 🟢 | 正常使用 |
| RK806 PMIC、RK8602 / RK8603 调压器 | 🟢 | 正常使用 |
| eMMC | 🟢 | 正常使用 |
| SD 卡 | 🟢 | 正常使用 |
| PCIe 3.0 x4 M.2 NVMe | 🟢 | 正常使用 |
| Mali-G610 GPU | 🟢 | 正常使用 |
| HDMI0 / HDMI1 | 🟢 | 正常使用 |
| 2*USB Type-A（CH334R USB 2.0 Hub） | 🟢 | 正常使用 |
| AT8563T RTC | 🟢 | 正常使用 |
| 调试串口 UART2（CH343G Type-C） | 🟢 | 正常使用 |
| I2C0–I2C7、SPI2、SARADC 与电位器 | 🟢 | 正常使用 |
| 2*千兆以太网（YT8531C / RTL8211F） | 🟢 | 正常使用 |
| 2*USB Type-C | 🟡 | 不支持 DP 音频输出、2*DP 同时异显；OTG 从设备模式未测试；DP 视频输出需修改内核（[文档](docs/fedora/linux-kernel-7.4/usb-c-displayport.md)） |
| ES8388 模拟音频（外放 / 耳机 / 麦克风） | 🟡 | 不支持开箱即用，需运行初始化脚本后方可使用（[脚本](docs/fedora/linux-kernel-7.4/scripts/audio-es8388.sh)） |
| 板载 RTL8733BU 无线模组（Wi-Fi / 蓝牙） | 🟡 | 不支持开箱即用，Wi-Fi 与蓝牙均需修改内核（[7.4 文档](docs/fedora/linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md)、[7.3 文档](docs/fedora/linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md)） |
| VPU / RGA | 🟡 | 不支持多核，硬件编解码未测试 |
| M.2 E-Key PCIe Wi-Fi / 蓝牙 | 🟡 | 未测试 |
| M.2 Key-B 5G 模组与 Nano SIM | 🟡 | 未测试 |
| SATA 3.0 | 🟡 | 未测试 |
| RS232 | 🟡 | 未测试 |
| RS485 | 🟡 | 未测试 |
| CAN1 | 🟡 | 未测试 |
| PWM3 12V 散热风扇 | 🟡 | 未测试 |
| 状态 LED 与 ADC 按键 | 🟡 | 未测试 |
| HDMI RX | 🟡 | 未测试 |
| NPU | 🟡 | 未测试 |
| MIPI DSI 显示屏与 GT911 触摸 | 🟡 | 未测试 |
| MIPI CSI 摄像头 | 🟡 | 未测试 |
| SH3001 六轴 IMU | 🟡 | 未测试 |

## 视频输出接口

| 接口 | Linux 接口名 | 硬件上限 | 主线实测上限 | 音频 | 热插拔 |
| --- | --- | --- | --- | :---: | :---: |
| HDMI 0 | `HDMI-A-1` | HDMI 2.1，8K@60 / 4K@120 |  **4K@60 / 2K@120 / 2K@144** | 支持 | 支持 |
| HDMI 1 | `HDMI-A-2` | HDMI 2.1，8K@60 / 4K@120 |  **4K@60 / 2K@120 / 2K@144** | 支持 | 支持 |
| USB Type-C0 DP | `DP-1` | DP 1.4，8K@30 / 4K@120 |  **4K@60 / 2K@120 / 2K@144** | 暂不支持 | 支持 |
| USB Type-C1 DP | `DP-2` | DP 1.4，8K@30 / 4K@120 |  **4K@60 / 2K@120 / 2K@144** | 暂不支持 | 支持 |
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
   - **原因**：主线内核下驱动 `DP0`/`DP1` 的 `VP2`（`dclk_vop2`）无法动态调频 `V0PLL`，只能对固定父时钟（`GPLL = 1188 MHz`、`CPLL = 1500 MHz`）作整数分频。若 Wayland 合成器（如 `niri`）将无法整除的 HDMI/EDID 模式（例如原生 2K@120Hz 的 `497.75 MHz`，或拔掉 HDMI 改插 DP 时按显示器型号沿用的临时模式）应用到 `DP-1`/`DP-2`，`dclk_vop2` 会大幅退频（如退至 `396 MHz`，偏频 −20.4%），导致显示器无法同步而黑屏。
   - **规避方法**：在桌面配置中**按接口名（`DP-1`/`DP-2` 与 `HDMI-A-1`/`HDMI-A-2`）分开配置**，避免按显示器型号共享模式覆盖；`DP-1`/`DP-2` 使用能被 `GPLL`/`CPLL` 整除的精确模式——如标准 CEA `3840x2160@60Hz`（`594 MHz = GPLL/2`）或自定义 `500.00 MHz = CPLL/3` 的 2K@120Hz modeline（`modeline 500.00 2560 2608 2640 2720 1440 1443 1448 1532 +hsync -vsync`），而 `HDMI-A-1`/`HDMI-A-2` 直接使用显示器原生 EDID 模式即可。
2. **USB-C DisplayPort 暂不支持音频输出**：主线 `dw-dp` 目前仅支持视频输出，音频请使用 HDMI 音频或主板 ES8388 模拟音频。
3. **2\*DP 无法同时独立输出**：当前主线 DTS 中 `DP0` 与 `DP1` 共享 `VP2`，默认最多 3 屏同时异显（`HDMI0` + `HDMI1` + 任选一路 DP）。
4. **正常启动 Linux 前需要拔掉连接主机的 Type-C0 OTG 线**：EDK2 UEFI 阶段未做 FUSB302 角色协商而会强制对外输出 5V VBUS，正常开机前请拔掉连接主机电脑的 OTG/烧录线（接显示器、扩展坞或 U 盘则无需拔除）。
5. **高回报率 USB 键盘在 UEFI / GRUB 下无响应**：部分 8 kHz 电竞键盘在预启动菜单无法输入，请改用 UART2 调试串口（`1500000 8N1`）或普通 125–1000 Hz 键盘操作。


## Fedora 适配文档

按内核版本整理的适配文档与自动化脚本见 [`docs/fedora/`](docs/fedora/)：