# Fedora + Linux 7.3：RTL8733BU Wi-Fi 与蓝牙配置

适用环境：

- 开发板：正点原子 ATK-DLRK3588
- 发行版：Fedora 45（aarch64）
- 内核版本：`7.3.11-300.fc45.aarch64`
- 无线芯片：Realtek RTL8733BU（USB `0bda:b733`，Wi-Fi + Bluetooth 组合）

> 如已升级到 Linux 7.4，请改用 [`../linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md`](../linux-kernel-7.4/wifi-bluetooth-rtl8733bu.md)（包含 7.4 API 兼容与 DKMS 方案）。

## Wi-Fi

主线内核不包含 RTL8733BU 驱动，需要编译 out-of-tree 驱动并打 Linux 7.3 兼容补丁。

### 1. 安装内核头文件

```bash
sudo dnf install -y kernel-devel-$(uname -r)
```

确认 `/lib/modules/$(uname -r)/build` 存在。

### 2. 获取驱动并应用 Linux 7.3 补丁

```bash
cd /tmp
git clone --depth 1 \
  https://github.com/Charliechen114514/rtl8733bu-linux-driver.git rtl8733bu
cd rtl8733bu
git apply /path/to/docs/fedora/linux-kernel-7.3/patches/rtl8733bu-linux-7.3.patch
```

补丁内容（[`patches/rtl8733bu-linux-7.3.patch`](patches/rtl8733bu-linux-7.3.patch)）：

- 将驱动内所有 `strncpy()` 替换为 `strscpy()`（Linux 7.3 已移除 `strncpy()`）。
- 适配 `cfg80211_ops.remain_on_channel` 新签名：通过值传入 `cookie`，并增加 `rx_addr`。
- 适配 `cfg80211_ops.mgmt_tx` 新签名：通过值传入 `cookie`。
- 不再设置已删除的 `WIPHY_FLAG_SUPPORTS_5_10_MHZ`。

### 3. 编译并安装模块

```bash
make -C /lib/modules/$(uname -r)/build \
  M=$PWD CONFIG_RTL8733BU=m modules -j8

sudo mkdir -p /lib/modules/$(uname -r)/extra
sudo cp 8733bu.ko /lib/modules/$(uname -r)/extra/
sudo depmod -a
sudo modprobe 8733bu
echo 8733bu | sudo tee /etc/modules-load.d/rtl8733bu.conf
```

### 4. 验证

```bash
lsmod | grep 8733bu
nmcli device status
nmcli device wifi list --rescan yes
```

## 蓝牙

芯片蓝牙部分由主线 `btusb`/`btrtl` 驱动支持：

```bash
sudo systemctl enable --now bluetooth
bluetoothctl show
```

日志中的 `Failed to read codec capabilities (-22)` 不影响控制器初始化及 BLE/BR/EDR 扫描，仅可能影响 HFP/SCO 语音通话音频。
