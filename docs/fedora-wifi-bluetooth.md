# Fedora 下 Wi-Fi（RTL8733BU）与蓝牙配置记录

测试环境：

- 开发板：正点原子 ATK-DLRK3588
- 系统：Fedora 45
- 内核：`7.3.11-300.fc45.aarch64`
- 无线芯片：Realtek RTL8733BU（USB `0bda:b733`，Wi-Fi + Bluetooth 组合）

## Wi-Fi

主线内核没有 RTL8733BU 驱动，需要编译 out-of-tree 驱动。

### 1. 安装内核头文件

```bash
sudo dnf install -y kernel-devel-$(uname -r)
```

确认 `/lib/modules/$(uname -r)/build` 存在。

### 2. 获取驱动并应用 Linux 7.3 兼容补丁

```bash
cd /tmp
git clone --depth 1 \
  https://github.com/Charliechen114514/rtl8733bu-linux-driver.git rtl8733bu
cd rtl8733bu
git apply /path/to/docs/patches/rtl8733bu-linux-7.3.patch
```

兼容补丁内容：

- 将驱动内所有 `strncpy()` 替换为 `strscpy()`（Linux 7.3 已移除 `strncpy()`）。
- 适配 `cfg80211_ops.remain_on_channel` 新签名：Linux 7.3 通过参数值返回 cookie，并增加 `rx_addr`。
- 适配 `cfg80211_ops.mgmt_tx` 新签名：Linux 7.3 通过参数值返回 cookie。
- 在 Linux 7.3 上不再设置已删除的 `WIPHY_FLAG_SUPPORTS_5_10_MHZ`。

### 3. 编译并安装模块

```bash
make -C /lib/modules/$(uname -r)/build \
  M=$PWD CONFIG_RTL8733BU=m modules -j8

sudo mkdir -p /lib/modules/$(uname -r)/extra
sudo cp 8733bu.ko /lib/modules/$(uname -r)/extra/
sudo depmod -a
sudo modprobe 8733bu
```

设置开机自动加载：

```bash
echo 8733bu | sudo tee /etc/modules-load.d/rtl8733bu.conf
```

### 4. 验证

```bash
lsmod | grep 8733bu
ip -br link
nmcli device status
nmcli device wifi list --rescan yes
```

成功结果：

- 模块 `8733bu` 加载。
- 出现无线接口：`wlan1`、`wlu1i2`。
- `NetworkManager` 识别为 `wifi` 设备。
- `nmcli device wifi list --rescan yes` 能扫描到周边 2.4G/5G 网络。
- 重启后模块自动加载，无线接口仍然出现。

连接到指定 Wi-Fi：

```bash
sudo nmcli device wifi connect "<SSID>" password "<PASSWORD>"
```

## 蓝牙

该芯片的蓝牙部分由主线 `btusb`/`btrtl` 驱动支持，无需额外模块。

### 1. 启用蓝牙服务

```bash
sudo systemctl enable --now bluetooth
```

### 2. 验证

```bash
bluetoothctl show
bluetoothctl power on
bluetoothctl scan on
```

成功结果：

- `hci0` 被识别为 Realtek 控制器，地址为 `DC:84:03:A3:29:A5`。
- `Powered: yes`、`PowerState: on`。
- `btmgmt info` 显示支持 `le`、`br/edr`、`ssp`、`secure-conn`、`cis-central` 等能力。
- `btmgmt find` / `bluetoothctl scan on` 能正常启动 discovery。

内核日志中仍有：

```text
Bluetooth: hci0: RTL: unknown IC info, lmp subver 8723, hci rev 000f, hci ver 000b
Bluetooth: hci0: RTL: assuming no firmware upload needed
Bluetooth: hci0: Failed to read codec capabilities (-22)
```

说明：

- `unknown IC info ... assuming no firmware upload needed`：主线 `btrtl` 没有该 RTL8733BU 的专门条目，按无需下载固件处理；控制器实际可用。
- `Failed to read codec capabilities (-22)`：SCO/语音 codec 能力读取失败，可能影响蓝牙通话音频（HFP/SCO），不影响控制器初始化、BLE/BR/EDR 扫描和普通蓝牙连接。
- 当前测试环境扫描期间未发现周边蓝牙设备，因此未做实际配对/连接测试。

## 一键检查

```bash
lsmod | grep -E '8733bu|bluetooth'
nmcli device status
bluetoothctl show
```
