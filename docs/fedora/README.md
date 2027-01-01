# Fedora 适配文档（ATK-DLRK3588）

本仓库固件已默认配置好主线启动模式，装完系统后按对应内核版本运行脚本即可完成硬件适配。

| 目录 / 文档 | 说明 |
| --- | --- |
| [`linux-kernel-7.4/`](linux-kernel-7.4/README.md) | Fedora 45（Linux 7.4）各硬件的一键配置脚本、补丁和说明（推荐） |
| [`linux-kernel-7.3/`](linux-kernel-7.3/wifi-bluetooth-rtl8733bu.md) | Fedora 45（Linux 7.3）旧内核下的无线网卡配置说明 |
| [`common/board-fixes.md`](common/board-fixes.md) | 各版本通用的板载外设说明与注意事项 |
| [`common/ethernet-rtl8211f.md`](common/ethernet-rtl8211f.md) | 有线网口无法正常联网时的排查与手动配置步骤 |
| [`common/ui-performance-tuning.md`](common/ui-performance-tuning.md) | 桌面流畅度与性能调优的手动说明 |
