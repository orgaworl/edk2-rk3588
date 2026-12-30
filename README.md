# 正点原子 ATK-DLRK3588 EDK2 UEFI 固件

本项目 fork 自 [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588)，并专门针对 **正点原子 ATK-DLRK3588** 开发板（Rockchip RK3588）完成适配，提供标准 UEFI 启动环境，可引导 Fedora 等主线 Linux 发行版及其他支持 UEFI 的操作系统。

## 外设在 Fedora 下的支持情况

| 外设 | Fedora 支持情况 | 说明 |
| --- | --- | --- |
| RK3588 CPU / SoC | 支持 | 8 核启动、PSCI、GIC、时钟和电源域正常 |
| RK806 PMIC、RK8602/RK8603 调压器 | 支持 | 启动和 CPU/GPU/NPU 调压正常 |
| eMMC | 支持 | UEFI 可放在 eMMC；需修复 GPT 备份表位置 |
| SD 卡 | 支持 | 可用于启动 UEFI 或作为存储 |
| PCIe 3.0 x4 M.2 NVMe | 支持 | Fedora 根分区所在盘，PCIe Gen3 x4 已验证 |
| PCIe 2.1 x1 | 未验证 | 驱动和 DTS 已配置，未接设备实测 |
| SATA 3.0 | 部分支持 / 未验证 | AHCI 驱动可用，当前 `SATA link down`，未接盘验证 |
| HDMI0 / HDMI1 输出 | 支持 | `rockchip-drm` 已绑定，Panthor GPU 已初始化；双路同时输出未完整验证 |
| USB-C DisplayPort（DP0 / DP1） | 部分支持 | 驱动已绑定；方向固定，未完整验证 HPD/EDID 和 PD Alt Mode |
| 双千兆以太网（GMAC0 / GMAC1，RTL8211F） | **部分支持（有已知问题）** | Fedora 7.2 的 RTL8211F PHY 驱动存在误读问题，需手动屏蔽 `realtek` 模块改用 `Generic PHY`；`end1` 千兆已验证，`end0` 未接/未验证 |
| USB 2.0 / USB 3.0 Host、USB-C OTG | 部分支持 | USB 存储、键鼠、Hub 可用；Type-C OTG/正反插和 FUSB302 未完整支持 |
| ES8388 模拟音频 | 部分支持 | `Analog` 声卡已正常注册；实际扬声器/耳机/麦克风未完整实测 |
| HDMI 音频 | 部分支持 | HDMI 声卡已注册，但日志存在 `hdmi-audio-codec` ASoC `-19` 告警 |
| HYM8563 RTC | 支持 | `rtc0` 已注册 |
| UART2 / UART3 | 支持 | UART2（1500000 8N1）控制台已验证 |
| I2C0–I2C7、SPI2（PMIC） | 支持 | 总线驱动正常，具体挂在总线上的外设见各行 |
| PWM3 风扇 | 部分支持 | 温控风扇配置为 55°C 起转，未做高负载实测 |
| 状态 LED、ADC 按键 | 部分支持 | DTS 已配置，功能未完整实测 |
| HDMI RX | 部分支持 | 驱动和 CMA 已配置，实际 HDMI 输入未验证 |
| RTL8733BU Wi-Fi | 支持（需额外驱动） | 主线需编译 RTL8733BU out-of-tree 驱动；已生成 `wlan1` / `wlu1i2`，Wi-Fi 扫描已验证，配置见 `docs/fedora-wifi-bluetooth.md` |
| Bluetooth | 部分支持 | `hci0` 可识别并启动 discovery；读取 codec capabilities 返回 `-22`，蓝牙音频未验证 |
| CAN1 | 部分支持 | `rockchip_canfd` 已加载，`can0` 可 `up`；未接总线设备做收发验证，且有 erratum 5 降频提示 |
| MIPI DSI 显示屏 | 不支持 | Vendor 面板使用 `simple-panel-dsi` 和初始化序列，主线需要额外面板驱动 |
| GT911 触摸 | 部分支持 | `i2c5` / `i2c6` 节点已加入；当前未接触摸硬件，probe 返回 `-6` |
| MIPI CSI / IMX415 摄像头 | 不支持 / 未适配 | 4 路 CSI 板级链路、供电和 pinctrl 尚未完成主线适配 |
| SH3001 IMU | 不支持 | 仅有 Vendor 私有驱动，需要移植到主线 IIO 或使用 out-of-tree 模块 |
| Mali GPU（Panthor） | 部分支持 | 内核 Panthor 驱动已初始化；用户态/实际 3D 加速未完整验证 |
| NPU | 部分支持 | `rocket` 驱动已加载；RKNN 用户态运行未验证 |
| VPU / RGA | 部分支持 | 单核实例可用，多核实例被忽略；编解码功能未完整验证 |

手动修复项（eMMC GPT、RTL8733BU Wi-Fi、Bluetooth、SH3001、MIPI 面板/摄像头）见：

- `docs/fedora-ethernet-rtl8211f.md`
- `docs/fedora-board-fixes.md`
- `docs/fedora-wifi-bluetooth.md`

## 编译

```bash
CROSS_COMPILE=aarch64-linux-gnu- ./build.sh -d atk-dlrk3588 -r RELEASE
```

编译产物为 `RK3588_NOR_FLASH.img`，可写入 SD 卡或 eMMC。

使用 Fedora 等主线 Linux 系统时，请在 UEFI Setup 中选择 `Compatibility Mode = Mainline`；内核版本低于 6.15 时请启用 `Force UEFI GOP Display`。

---

# EDK2 UEFI Firmware for Alientek ATK-DLRK3588

This project is a fork of [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588), adapted specifically for the **Alientek ATK-DLRK3588** development board (Rockchip RK3588). It provides a standard UEFI boot environment for booting mainline Linux distributions such as Fedora, as well as other UEFI-compatible operating systems.

## Peripheral Support under Fedora

| Peripheral | Fedora support | Notes |
| --- | --- | --- |
| RK3588 CPU / SoC | Supported | 8-core boot, PSCI, GIC, clocks and power domains work |
| RK806 PMIC, RK8602/RK8603 regulators | Supported | CPU/GPU/NPU voltage scaling works |
| eMMC | Supported | UEFI can be stored on eMMC; GPT backup header needs repair |
| SD card | Supported | Can boot UEFI or be used as storage |
| PCIe 3.0 x4 M.2 NVMe | Supported | Fedora root disk; PCIe Gen3 x4 verified |
| PCIe 2.1 x1 | Untested | Driver and DTS configured; no device tested |
| SATA 3.0 | Partial / untested | AHCI driver loads; currently `SATA link down`, no disk tested |
| HDMI0 / HDMI1 output | Supported | `rockchip-drm` bound and Panthor GPU initialized; simultaneous dual output untested |
| USB-C DisplayPort (DP0 / DP1) | Partial | Driver bound; fixed orientation, HPD/EDID and PD Alt Mode not fully verified |
| Dual Gigabit Ethernet (GMAC0 / GMAC1, RTL8211F) | **Partial (known issue)** | Fedora 7.2 RTL8211F PHY driver misreads PHY status; requires blacklisting `realtek` and using `Generic PHY`; `end1` verified at 1Gbps, `end0` untested |
| USB 2.0 / USB 3.0 Host, USB-C OTG | Partial | USB storage, keyboard/mouse and hubs work; Type-C OTG/orientation and FUSB302 not fully supported |
| ES8388 analog audio | Partial | `Analog` card registers correctly; speaker/headphone/microphone not fully tested |
| HDMI audio | Partial | HDMI cards register, but `hdmi-audio-codec` logs ASoC `-19` errors |
| HYM8563 RTC | Supported | `rtc0` registered |
| UART2 / UART3 | Supported | UART2 console (1500000 8N1) verified |
| I2C0–I2C7, SPI2 (PMIC) | Supported | Bus drivers work; attached devices are listed in their own rows |
| PWM3 cooling fan | Partial | Thermal fan starts at 55°C; not stress-tested |
| Status LED, ADC keys | Partial | Configured in DTS; not fully tested |
| HDMI RX | Partial | Driver and CMA configured; actual HDMI input untested |
| RTL8733BU Wi-Fi | Supported (extra driver required) | Mainline requires building the RTL8733BU out-of-tree driver; `wlan1` / `wlu1i2` are created and Wi-Fi scanning is verified; see `docs/fedora-wifi-bluetooth.md` |
| Bluetooth | Partial | `hci0` is detected and discovery starts; reading codec capabilities fails with `-22`, Bluetooth audio untested |
| CAN1 | Partial | `rockchip_canfd` loads and `can0` can be brought up; no bus traffic tested, erratum 5 clock warning present |
| MIPI DSI panel | Not supported | Vendor panel uses `simple-panel-dsi` and init sequences; a mainline panel driver is required |
| GT911 touch | Partial | `i2c5` / `i2c6` nodes added; no touch hardware attached, probe fails with `-6` |
| MIPI CSI / IMX415 camera | Not supported / not adapted | 4-lane CSI board wiring, power and pinctrl not yet adapted |
| SH3001 IMU | Not supported | Vendor-only driver; needs IIO port or out-of-tree module |
| Mali GPU (Panthor) | Partial | Kernel Panthor driver initializes; userspace/3D acceleration not fully verified |
| NPU | Partial | `rocket` driver loads; RKNN userspace untested |
| VPU / RGA | Partial | Single-core instances work; multi-core instances ignored; codec functionality not fully verified |

Manual fixes (eMMC GPT, RTL8733BU Wi-Fi, Bluetooth, SH3001, MIPI panel/camera):

- `docs/fedora-ethernet-rtl8211f.md`
- `docs/fedora-board-fixes.md`
- `docs/fedora-wifi-bluetooth.md`

## Build

```bash
CROSS_COMPILE=aarch64-linux-gnu- ./build.sh -d atk-dlrk3588 -r RELEASE
```

The build produces `RK3588_NOR_FLASH.img`, which can be written to an SD card or eMMC.

For Fedora or other mainline Linux systems, select `Compatibility Mode = Mainline` in UEFI Setup; enable `Force UEFI GOP Display` when using kernels older than 6.15.
