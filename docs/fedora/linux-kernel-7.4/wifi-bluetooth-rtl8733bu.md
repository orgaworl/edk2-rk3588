# Fedora + Linux 7.4：RTL8733BU Wi-Fi 与蓝牙配置（含 DKMS）

适用环境：

- 开发板：正点原子 ATK-DLRK3588
- 发行版：Fedora 45（aarch64）
- 内核版本：`7.4.0-458.vanilla.fc45.aarch64`
- 无线芯片：Realtek RTL8733BU（USB `0bda:b733`，Wi-Fi + Bluetooth 组合）

## 相对 Linux 7.3 的新增内核 API 变更

在保留全部 Linux 7.3 兼容改动（`strscpy`、`remain_on_channel` / `mgmt_tx`、`WIPHY_FLAG_SUPPORTS_5_10_MHZ`）的基础上，[`patches/rtl8733bu-linux-7.4.patch`](patches/rtl8733bu-linux-7.4.patch) 额外修复了 3 项 Linux 7.4 问题：

1. **`net_device_ops.ndo_do_ioctl` 移除**（`os_dep/linux/os_intfs.c`）：在 `>= 7.4.0` 上，将 `is_rtw_ndev()`、`rtw_netdev_ops` 与 `rtw_netdev_vir_if_ops` 中的 `ndo_do_ioctl` 切换为 `ndo_eth_ioctl`。
2. **`cfg80211_ops` 密钥回调签名变更**（`os_dep/linux/ioctl_cfg80211.c`）：在 `>= 7.4.0` 上，`add_key` / `get_key` / `del_key` 第 5 参数由 `bool pairwise` 改为 `enum nl80211_key_type key_type`，在 `*_wdev` 包装函数中转换为 `key_type == NL80211_KEYTYPE_PAIRWISE`。
3. **消除 `rtw_set_rtnl_lock_holder` 内核 `WARNING` 与内核污染**（`os_dep/linux/os_intfs.c`）：Linux 6.12+/7.x 的 `cfg80211 reg_todo` 不再持 `rtnl_lock`，在 `>= 6.12.0` 上跳过过时的 `rtw_warn_on(!rtnl_is_locked())`，避免每次加载模块触发内核堆栈并污染内核（`Tainted: W`）。

## 安装与 DKMS 持久化配置

### 1. 安装依赖与内核头文件

```bash
sudo dnf install -y kernel-devel-$(uname -r) kernel-devel-matched dkms
```

确认 `/lib/modules/$(uname -r)/build` 指向当前 7.4 内核源码目录。

### 2. 拉取源码并应用 Linux 7.4 补丁

```bash
cd /tmp
git clone --depth 1 \
  https://github.com/Charliechen114514/rtl8733bu-linux-driver.git rtl8733bu
cd rtl8733bu
git apply /path/to/docs/fedora/linux-kernel-7.4/patches/rtl8733bu-linux-7.4.patch
```

### 3. 注册 DKMS（推荐：后续升级内核自动重编）

```bash
sudo rm -rf /usr/src/rtl8733bu-1.0
sudo cp -a /tmp/rtl8733bu /usr/src/rtl8733bu-1.0
sudo rm -rf /usr/src/rtl8733bu-1.0/.git

sudo tee /usr/src/rtl8733bu-1.0/dkms.conf >/dev/null <<'EOF'
PACKAGE_NAME="rtl8733bu"
PACKAGE_VERSION="1.0"
MAKE[0]="make -C ${kernel_source_dir} M=${dkms_tree}/${PACKAGE_NAME}/${PACKAGE_VERSION}/build CONFIG_RTL8733BU=m modules -j$(nproc)"
BUILT_MODULE_NAME[0]="8733bu"
DEST_MODULE_LOCATION[0]="/extra"
AUTOINSTALL="yes"
EOF

sudo dkms add -m rtl8733bu -v 1.0
sudo dkms build -m rtl8733bu -v 1.0
sudo dkms install -m rtl8733bu -v 1.0
sudo systemctl enable --now dkms.service
echo 8733bu | sudo tee /etc/modules-load.d/rtl8733bu.conf
```

### 4. 日志降噪与接口防重命名冲突

```bash
# 压低驱动日志等级（默认 4 会大量刷 RTW: 调试信息，设为 2 仅输出错误）
echo "options 8733bu rtw_drv_log_level=2" | sudo tee /etc/modprobe.d/rtl8733bu.conf

# 保留并发双接口内核名 wlan0/wlan1，避免 udev 将两个接口同时改名为 wlu1i2 报错
sudo mkdir -p /etc/systemd/network
sudo tee /etc/systemd/network/80-rtl8733bu.link >/dev/null <<'EOF'
[Match]
Driver=rtl8733bu

[Link]
NamePolicy=kernel
EOF

# 仅让 NetworkManager 托管主接口 wlan0，避免单射频双虚拟接口同时连接 2.4G/5G 产生信道抢占
sudo tee /etc/NetworkManager/conf.d/99-rtl8733bu-single-if.conf >/dev/null <<'EOF'
[keyfile]
unmanaged-devices=interface-name:wlan1
EOF
```

### 5. 加载与验证

```bash
sudo modprobe 8733bu
dkms status
modinfo 8733bu | head -n 5
nmcli device status
```

预期结果：

```text
rtl8733bu/1.0, 7.4.0-458.vanilla.fc45.aarch64, aarch64: installed
filename: /lib/modules/7.4.0-458.vanilla.fc45.aarch64/extra/8733bu.ko.xz
```

## 蓝牙

RTL8733BU 蓝牙实际对应 Realtek `RTL8723FU`（`lmp_subver=0x8723, hci_rev=0x000f, hci_ver=0x0b, project_id=19`），Linux 7.4 主线 `btrtl.c` 缺少该条目，需要下载 `rtl8723fu` 固件并安装打补丁的 `btrtl` DKMS 模块。

可直接运行一键脚本自动完成固件下载、补丁应用、DKMS 安装与模块重载：

```bash
sudo ./scripts/bluetooth-rtl8733bu.sh
```

详细原理与手动步骤见 [`usb-c-displayport.md`](usb-c-displayport.md) 与 [`patches/btrtl-rtl8733bu.patch`](patches/btrtl-rtl8733bu.patch)。
