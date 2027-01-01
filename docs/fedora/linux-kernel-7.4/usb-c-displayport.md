# Linux 7.4 下 USB-C DisplayPort（DP0 / DP1）与 RTL8733BU 蓝牙适配说明

## 一、USB-C DisplayPort（DP0 / DP1）

### 根因

1. **主线 DTS 缺失 Type-C DP Alt Mode 与桥接图**（已在仓库 `devicetree/mainline/rk3588-alientek-dlrk3588.dts` 修复并编入 UEFI 固件）：
   - `usbc0` / `usbc1` 的 `usb-c-connector` 缺少 `altmodes { displayport { svid = /bits/ 16 <0xff01>; vdo = <0xffffffff>; }; };`，导致 `typec_displayport` 无法激活。
   - `usbdp_phy0` / `usbdp_phy1` 使用已废弃的 `port` 节点而非 Linux 7.4 所需的 `ports`（`port@0..3`），导致 `phy-rockchip-usbdp` 未注册 `drm_aux_bridge`。
   - 缺少 `&dp0_out` / `&dp1_out` 指向 `usbdp_phy0/1` `port@2` 的连接。
2. **Linux 7.4 主线 `dw-dp.c` 尚未支持 USB-C OOB HPD**：
   - USB-C DP Alt Mode 没有独立硬件 HPD 引脚，HPD 由 USB-PD VDM 通过 `aux_hpd_bridge` -> `aux_bridge` 带外上报。
   - 主线 `drivers/gpu/drm/bridge/synopsys/dw-dp.c` 仅轮询硬件 `DW_DP_HPD_STATUS`，既未挂载 `next_bridge`，也未实现 `.hpd_notify` 驱动 `DW_DP_CCTL.FORCE_HPD`。

### 解决方案（DKMS 补丁模块）

使用 [`patches/dw-dp-rk3588-typec-hpd.patch`](patches/dw-dp-rk3588-typec-hpd.patch) 为 `dw-dp.c` 增加 `next_bridge` 挂载与 `.hpd_notify` (`FORCE_HPD`)，并通过 DKMS 安装为 `dw-dp-rk3588-typec/1.0`（覆盖主线 `dw-dp.ko.xz`）：

```bash
sudo mkdir -p /usr/src/dw-dp-rk3588-typec-1.0
# 下载当前内核对应的 dw-dp.c 并应用 patches/dw-dp-rk3588-typec-hpd.patch
sudo tee /etc/depmod.d/dw-dp-rk3588-typec.conf >/dev/null <<'EOF'
override dw-dp * updates/dkms
override dw-dp * extra
EOF
sudo dkms add -m dw-dp-rk3588-typec -v 1.0
sudo dkms build -m dw-dp-rk3588-typec -v 1.0
sudo dkms install -m dw-dp-rk3588-typec -v 1.0 --force
sudo depmod -a
```

重刷包含最新 DTS 的 `RK3588_NOR_FLASH.img` 并重启后，`fusb302` 自动协商 DP Alt Mode（4-lane Pin C / 2-lane Pin D），`dw-dp` 收到 `OOB HPD notify: connected` 并读取完整 4K EDID。

---

## 二、RTL8733BU 蓝牙（`0bda:b733`）

### 根因

RTL8733BU 蓝牙部分上报 `lmp_subver=0x8723, hci_rev=0x000f, hci_ver=0x0b`，实际对应 Realtek 内部芯片型号 **RTL8723FU**（`project_id = 19`）。主线 Linux 7.4 的 `btrtl.c` 缺少该条目，导致跳过固件下载并报 `unknown IC info` 与 `Failed to read codec capabilities (-22)`，蓝牙无法扫描任何设备。

### 解决方案（固件 + `btrtl` DKMS 补丁）

1. 安装 `rtl8723fu` 蓝牙固件（来源 `wirenboard/wb-firmware-realtek`）：
   ```bash
   sudo curl -fsSL https://raw.githubusercontent.com/wirenboard/wb-firmware-realtek/main/rtl8723fu_fw.bin -o /lib/firmware/rtl_bt/rtl8723fu_fw.bin
   sudo curl -fsSL https://raw.githubusercontent.com/wirenboard/wb-firmware-realtek/main/rtl8723fu_config.bin -o /lib/firmware/rtl_bt/rtl8723fu_config.bin
   ```
2. 下载主线 `drivers/bluetooth/btrtl.{c,h}`，应用 [`patches/btrtl-rtl8733bu.patch`](patches/btrtl-rtl8733bu.patch)，通过 DKMS 编译安装 `btrtl-rtl8733bu/1.0` 并写入 `/etc/depmod.d/btrtl-rtl8733bu.conf` 覆盖系统自带 `btrtl.ko.xz`。
3. 重载模块或重启后，`dmesg` 显示成功加载 `rtl_bt/rtl8723fu_fw.bin`（`fw version 0xd9d73187`），`Failed to read codec capabilities (-22)` 消失，经典蓝牙（BR/EDR）与 BLE 扫描均恢复正常。
