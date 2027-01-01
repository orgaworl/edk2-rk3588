# Fedora 桌面 UI 与 GPU/CPU 性能调优（RK3588）

本文记录在正点原子 ATK-DLRK3588（Fedora 45 + 主线内核 + Panthor + Mesa）上实测定位到的桌面 UI 性能瓶颈及持久化优化方案，适用于 Linux 7.3 / 7.4 及以上主线内核。

## 实测瓶颈分析

1. **GPU 调频极度保守**：主线 `panthor`（Mali-G610）默认使用 `simple_ondemand` 且 `polling_interval = 50ms`，实测 97.7% 的时间停留在 `300 MHz` 最低频，窗口拖动与动画启动阶段来不及升频即掉帧。
2. **CPU 电源策略偏保守**：Fedora 默认 `tuned` 为 `balanced`，4 颗 A76 大核平时停在 `1.2 GHz`，交互突发延迟较高。
3. **非整数分数缩放开销**：在 2560×1600 等高分屏上开启 133% 等非整数缩放会引入额外离屏重采样带宽开销；优先使用整数缩放（100% 配合 GNOME 字体放大）。

## 使用一键调优脚本

脚本位置：[`scripts/rk3588-ui-perf-tune.sh`](scripts/rk3588-ui-perf-tune.sh)

```bash
# 1. 应用 GPU 性能模式（锁定 850MHz / target 1000MHz）+ tuned latency-performance + 交互调度优化，并安装开机持久化服务
sudo ./rk3588-ui-perf-tune.sh apply

# （可选）若希望待机更省电、兼顾 UI 响应（600MHz 底频 + 10ms 采样周期）
sudo ./rk3588-ui-perf-tune.sh apply --gpu-mode responsive

# 2. 查看当前 GPU/CPU 频率、温度、风扇和持久化状态（脚本会自动安装到 /usr/local/bin/）
rk3588-ui-perf-tune.sh status

# 3. （可选）GNOME 桌面层优化：配合 100% 整数缩放放大字体 / 切换 GTK4 渲染器 / 关闭插电自动休眠
rk3588-ui-perf-tune.sh gnome-tune --text-scale 1.25 --disable-ac-suspend
rk3588-ui-perf-tune.sh gnome-tune --gsk ngl    # 或 vulkan / auto

# 4. 一键恢复 Fedora 默认配置
sudo rk3588-ui-perf-tune.sh revert
```

## 持久化机制说明

- **GPU 调频**：`/etc/modules-load.d/rk3588-gpu-perf.conf` 自动加载 `governor_performance`，`/etc/systemd/system/rk3588-gpu-perf.service`（`After=systemd-modules-load.service local-fs.target`，等待 `/sys/class/devfreq/fb000000.gpu/governor` 就绪后写入）开机自动生效。
- **CPU / 系统调优**：`tuned` 持久化保存当前 profile（如 `latency-performance` 或自定义 `rk3588-desktop-perf`）。
- **交互调度**：`/etc/sysctl.d/99-rk3588-ui.conf` 开启 `kernel.sched_autogroup_enabled = 1`。

## 桌面与应用层进一步提速（Wayland / Electron / 后台精简）

1. **避免 120Hz 下非整数分数缩放**：将显示器缩放保持在 `100%`（`<scale>1</scale>`），改用字体缩放：
   ```bash
   gsettings set org.gnome.desktop.interface text-scaling-factor 1.25
   ```
2. **强制 Electron / GTK4 / Firefox 走原生 Wayland 与 GPU 加速**：
   - `~/.config/environment.d/90-rk3588-ui.conf`：设置 `ELECTRON_OZONE_PLATFORM_HINT=auto`、`GSK_RENDERER=ngl`、`MOZ_ENABLE_WAYLAND=1`
   - `~/.config/code-flags.conf`：添加 `--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations,UseOzonePlatform --enable-gpu-rasterization --enable-zero-copy`
3. **精简动画与无关后台服务**：
   ```bash
   gsettings set org.gnome.desktop.interface enable-animations false
   sudo systemctl disable --now ModemManager.service cups.service cups.socket cups.path stratisd.service atd.service
   ```
4. **外设回报率建议**：在 ARM64 Wayland/GNOME 下，建议将高回报率游戏鼠标/键盘设置在 `1000Hz`（或 `500Hz`），避免 4K/8K Hz 中断打满合成器主线程。

> 注：RK3588 主线 `panthor` 通过 CRU 时钟树分频，请求 `1000 MHz` 时会向下对齐到 NPLL 的 `850 MHz`，属主线正常行为；满频待机核心温度约 42–53°C（风扇 55°C 起转）。
