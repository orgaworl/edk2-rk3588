# Fedora 45 + Linux 7.4 硬件适配（ATK-DLRK3588）

## 一键配置脚本

直接按需运行对应硬件脚本即可（如 `sudo ./scripts/wifi-rtl8733bu.sh`），支持加 `status` 查看状态、加 `revert` 恢复默认：

| 脚本 | 对应硬件 | 干了什么 |
| --- | --- | --- |
| [`scripts/emmc.sh`](scripts/emmc.sh) | 板载存储 | 修复烧录固件后板载存储的分区表提示 |
| [`scripts/ethernet-rtl8211f.sh`](scripts/ethernet-rtl8211f.sh) | 双千兆有线网口 | 仅旧版固件需要，新版固件已自动识别双口千兆 |
| [`scripts/wifi-rtl8733bu.sh`](scripts/wifi-rtl8733bu.sh) | 无线 Wi-Fi | 自动安装适配 7.4 内核的无线驱动，减少日志干扰并稳定连网 |
| [`scripts/bluetooth-rtl8733bu.sh`](scripts/bluetooth-rtl8733bu.sh) | 蓝牙 | 自动补齐蓝牙固件和驱动，让蓝牙能正常搜索并连接设备 |
| [`scripts/usb-c-displayport.sh`](scripts/usb-c-displayport.sh) | Type-C 视频输出 | 补齐驱动的插拔识别与画面格式协商，让 Type-C 正常亮屏输出 |
| [`scripts/audio-es8388.sh`](scripts/audio-es8388.sh) | 模拟音频与麦克风 | 开机自动取消静音并开启共享时钟，让外放、耳机和麦克风正常工作 |
| [`scripts/gpu-mali-g610.sh`](scripts/gpu-mali-g610.sh) | 显卡与桌面性能 | 开启显卡和系统高性能模式，提升桌面滑动与动画流畅度 |

> 有线网口和 Type-C 视频输出脚本执行完后需重启生效。

## 详细说明与补丁

- [`wifi-bluetooth-rtl8733bu.md`](wifi-bluetooth-rtl8733bu.md)：无线网卡与蓝牙的手动配置步骤
- [`usb-c-displayport.md`](usb-c-displayport.md)：Type-C 视频输出与蓝牙适配的详细记录
- [`patches/`](patches/)：上述脚本自动使用的内核驱动补丁文件
