# Fedora 板级手动修复与未完成硬件说明

本文记录无法仅通过修改 `edk2-rk3588` 仓库源码完成的 Fedora 通用板级配置和驱动事项。网口 RTL8211F 问题见 [`ethernet-rtl8211f.md`](ethernet-rtl8211f.md)，UI/GPU 性能调优见 [`ui-performance-tuning.md`](ui-performance-tuning.md)。

## 1. 修复 eMMC GPT 备份表位置

现象：

```text
GPT:Primary header thinks Alt. header is not at the end of the disk.
GPT:32767 != 122159103
GPT:Alternate GPT header not at the end of the disk.
GPT: Use GNU Parted to correct GPT errors.
```

原因是把为小镜像生成的 GPT 写入 58.3 GiB eMMC 后，备份 GPT 仍指向镜像末尾，而不是整块 eMMC 的最后一个 LBA。不影响 UEFI 启动，但分区工具可能报错。

在 Fedora 中执行：

```bash
sudo dnf install -y gdisk
sudo sgdisk -e /dev/mmcblk0
sudo partprobe /dev/mmcblk0
```

确认：

```bash
sudo sgdisk -v /dev/mmcblk0
sudo parted /dev/mmcblk0 print
```

注意：如果 eMMC 后续还要存放 Fedora，保留前 1 MiB～9 MiB 的 `uboot` 分区；该命令只迁移备份 GPT，不会删除现有分区。

## 2. RTL8733BU Wi-Fi 驱动（按内核版本安装 / DKMS）

按目标内核版本查阅对应文档与补丁：

- Linux 7.3（`7.3.11-300.fc45.aarch64`）：[`../linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md`](../linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md) / [`../linux-kernel-7.3/patches/rtl8733bu-linux-7.3.patch`](../linux-kernel-7.3/patches/rtl8733bu-linux-7.3.patch)
- Linux 7.4（`7.4.0-458.vanilla.fc45.aarch64`，含 DKMS 方案）：[`../linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md`](../linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md) / [`../linux-kernel-7.4/patches/rtl8733bu-linux-7.4.patch`](../linux-kernel-7.4/patches/rtl8733bu-linux-7.4.patch)

## 3. Bluetooth (hci0) codec 能力读取失败

日志：

```text
Bluetooth: hci0: RTL: unknown IC info, lmp subver 8723, hci rev 000f, hci ver 000b
Bluetooth: hci0: RTL: assuming no firmware upload needed
Bluetooth: hci0: Failed to read codec capabilities (-22)
```

`hci0` 已创建且 `Powered: yes`，`btmgmt` 支持 LE/BR/EDR，discovery 能正常启动；但 SCO/蓝牙通话音频的 codec capabilities 读取失败。若只需要 BLE/普通蓝牙数据可以暂时忽略；若需要蓝牙音频，需要进一步确认固件和 RTL8733BU/RTL8723 蓝牙驱动支持。该问题当前不属于 UEFI 或 DTS 可修复范围。

## 4. SH3001 IMU（手动驱动移植）

Vendor SDK 中 SH3001 加速度计/陀螺仪驱动位于：

```text
drivers/input/sensors/accel/sh3001_acc.c
drivers/input/sensors/gyro/sh3001_gyro.c
```

它们不是主线内核驱动，依赖 Rockchip sensor 私有框架。Fedora 主线没有对应驱动，当前仅保留 I2C4 总线，不会出现加速度计/陀螺仪设备。需要：

- 将 SH3001 驱动移植到主线 IIO 框架，或
- 以 out-of-tree 模块方式编译并加载 vendor 驱动。

接线信息（来自 Vendor DTS）：SH3001 位于 `i2c4` 地址 `0x36`，中断引脚为 `GPIO2_PC4`。

## 5. MIPI DSI 显示屏与 GT911 触摸

仓库的主线 DTS 已加入两路 GT911 触摸节点：

- `i2c5` 地址 `0x14`：DSI0 触摸，中断 `GPIO3_PC0`，复位 `GPIO3_PC1`
- `i2c6` 地址 `0x14`：DSI1 触摸，中断 `GPIO3_PD5`，复位 `GPIO3_PA6`

使用主线内核的 `goodix,gt911` 驱动即可识别触摸，不需要额外 Linux 补丁。

但 **MIPI 面板本身需要额外面板驱动**：Vendor 面板使用 Rockchip BSP 的 `simple-panel-dsi` 和 `panel-init-sequence`，主线 `panel-simple` 不支持该初始化序列。要在 Fedora 主线点亮板载 1080x1920 等 MIPI 面板，需要把 Vendor 面板初始化序列移植为 Linux 面板驱动（或使用包含该面板驱动的 BSP 内核），仅修改 UEFI DTS 不够。

## 6. IMX415 MIPI 摄像头

主线内核已有 `sony,imx415` 传感器以及 `rk3588-vicap` / `rk3588-mipi-csi2` / `rk3588-csi-dphy` 驱动；但本板有 4 路 CSI 摄像头接口、独立电源和复位 GPIO，Vendor 使用 Rockchip BSP 的 `rkcif`/`rkisp` 管线。主线需要按 4 路摄像头逐路补充 DTS、电源/GPIO pinctrl 和链路配置后才能使用；当前仓库尚未启用摄像头链路，这属于后续主线适配工作。
