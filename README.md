# 正点原子 ATK-DLRK3588 EDK2 UEFI 固件

本项目 fork 自 [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588)，并专门针对 **正点原子 ATK-DLRK3588** 开发板（Rockchip RK3588）完成适配，提供标准 UEFI 启动环境，可引导 Fedora 等主线 Linux 发行版及其他支持 UEFI 的操作系统。

## 支持的硬件

- Rockchip RK3588 处理器
- RK806 电源管理芯片、RK8602/RK8603 调压器
- eMMC、SD 卡
- PCIe 3.0 x4 M.2 NVMe 固态硬盘
- PCIe 2.1 x1（M.2 / Mini-PCIe）
- SATA 3.0
- HDMI0 / HDMI1 显示输出
- USB-C DisplayPort（DP0 / DP1，固定方向使用）
- 双千兆网口（GMAC0 / GMAC1，RTL8211F）
- USB 2.0 / USB 3.0 Host、USB-C OTG
- ES8388 音频编解码器、扬声器/耳机功放、HDMI 音频
- HYM8563 实时时钟
- UART2 调试串口（1500000 8N1）、UART3
- I2C0–I2C7、SPI2（PMIC）
- PWM3 温控风扇、状态 LED、ADC 按键
- HDMI 输入（主线 DTB 已配置，系统侧支持取决于内核）

## 编译

```bash
CROSS_COMPILE=aarch64-linux-gnu- ./build.sh -d atk-dlrk3588 -r RELEASE
```

编译产物为 `RK3588_NOR_FLASH.img`，可写入 SD 卡或 eMMC。

使用 Fedora 等主线 Linux 系统时，请在 UEFI Setup 中选择 `Compatibility Mode = Mainline`；内核版本低于 6.15 时请启用 `Force UEFI GOP Display`。

---

# EDK2 UEFI Firmware for Alientek ATK-DLRK3588

This project is a fork of [edk2-porting/edk2-rk3588](https://github.com/edk2-porting/edk2-rk3588), adapted specifically for the **Alientek ATK-DLRK3588** development board (Rockchip RK3588). It provides a standard UEFI boot environment for booting mainline Linux distributions such as Fedora, as well as other UEFI-compatible operating systems.

## Supported Hardware

- Rockchip RK3588 SoC
- RK806 PMIC, RK8602/RK8603 regulators
- eMMC, SD card
- PCIe 3.0 x4 M.2 NVMe SSD
- PCIe 2.1 x1 (M.2 / Mini-PCIe)
- SATA 3.0
- HDMI0 / HDMI1 output
- DisplayPort over USB-C (DP0 / DP1, fixed orientation)
- 2x Gigabit Ethernet (GMAC0 / GMAC1, RTL8211F)
- USB 2.0 / USB 3.0 Host, USB-C OTG
- ES8388 audio codec, speaker/headphone amplifiers, HDMI audio
- HYM8563 RTC
- UART2 debug console (1500000 8N1), UART3
- I2C0–I2C7, SPI2 (PMIC)
- PWM3 cooling fan, status LED, ADC keys
- HDMI input (configured in mainline DTB; OS support depends on the kernel)

## Build

```bash
CROSS_COMPILE=aarch64-linux-gnu- ./build.sh -d atk-dlrk3588 -r RELEASE
```

The build produces `RK3588_NOR_FLASH.img`, which can be written to an SD card or eMMC.

For Fedora or other mainline Linux systems, select `Compatibility Mode = Mainline` in UEFI Setup; enable `Force UEFI GOP Display` when using kernels older than 6.15.
