# Fedora 网口异常（RTL8211F / GMAC1）配置说明

本文说明正点原子 ATK-DLRK3588 在 Fedora 主线内核下，GMAC1（`end1`）反复重置、无法获取 IP、开机等待约 60 秒的问题原因与配置方法。

## 问题现象

- `ethtool end1` 显示 `Speed: 10Mb/s`、`Duplex: Half`，但实际链路为千兆。
- 内核日志反复出现：

  ```text
  RTL8211F Gigabit Ethernet stmmac-1:01: Downshift occurred ... check cabling!
  rk_gmac-dwmac fe1c0000.ethernet end1: Link is Up - 10Mbps/Half - flow control off
  rk_gmac-dwmac fe1c0000.ethernet end1: NETDEV WATCHDOG: transmit queue 1 timed out
  rk_gmac-dwmac fe1c0000.ethernet end1: Reset adapter.
  ```

- DHCP 反复重启并拿不到租约，`NetworkManager-wait-online.service` 等待 60 秒后失败，开机耗时约 1 分 16 秒。

## 原因

Fedora 7.2 主线内核的 `realtek` PHY 驱动读取 RTL8211F 的 `PHYSR` 寄存器时，没有先切换到 Page `0xA43`，直接读取 `MII_RESV2`（`0x1A`）得到 `0x0000`，误判为 `10Mbps/Half`。

于是 MAC 按 10Mbps/Half 配置，而 PHY 实际工作在 1000Mbps/Full，发送队列超时并触发 `NETDEV WATCHDOG` 重置网卡，形成死循环。这不是网线或物理链路故障。

## 临时解决方案：使用 Generic PHY 驱动

让内核不再加载有问题的 `realtek` PHY 驱动，改由通用 `Generic PHY` 驱动管理 RTL8211F。

### 1. 在 Fedora 中创建模块配置

安装好的 Fedora 或 Fedora Live 环境下执行：

```bash
sudo tee /etc/modprobe.d/blacklist-realtek.conf >/dev/null <<'EOF'
blacklist realtek
install realtek /bin/true
EOF
```

### 2. 重新生成 initramfs

如果系统已经安装到 NVMe/eMMC，需要把模块屏蔽配置写入 initramfs：

```bash
sudo dracut --force
```

### 3. 重启

```bash
sudo reboot
```

## 验证

重启进入系统后执行：

```bash
lsmod | grep realtek
readlink /sys/bus/mdio_bus/devices/stmmac-1:01/driver
ethtool end1 | grep -E 'Speed:|Duplex:|Link detected:'
```

预期结果：

```text
lsmod | grep realtek
# 无输出

readlink /sys/bus/mdio_bus/devices/stmmac-1:01/driver
# .../drivers/Generic PHY

ethtool end1
# Speed: 1000Mb/s
# Duplex: Full
# Link detected: yes
```

再检查地址和连通性：

```bash
ip -br addr show end1
ping -c 3 192.168.31.1
```

## 可选：避免无网络时启动等待

如果网口暂时没有接网线，或者不需要开机等待网络，可禁用：

```bash
sudo systemctl disable NetworkManager-wait-online.service
```

网口修复后该服务并非必须禁用；禁用可以进一步缩短启动时间。

## 后续

该配置是规避 Fedora 7.2 内核 RTL8211F `PHYSR` 读取 bug 的临时方案。如果后续 Fedora 内核更新修复了 `realtek` PHY 驱动的问题，可删除配置并重新生成 initramfs：

```bash
sudo rm -f /etc/modprobe.d/blacklist-realtek.conf
sudo dracut --force
sudo reboot
```

重新启用 `NetworkManager-wait-online.service`（如需）：

```bash
sudo systemctl enable NetworkManager-wait-online.service
```
