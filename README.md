# GBA4iOS Xbox HID · 01 版

简体中文 · [English](README.en.md) · [☕ 赞赏](SUPPORT.md)

用 Xbox Wireless Controller 通过蓝牙连接 iPad 3（New iPad），即可在 GBA4iOS 中玩 GBA 游戏。按手柄中央的分享键可打开模拟器暂停菜单。游戏画面不显示手柄状态文字。

## 兼容性与准备

已测试的组合为 iPad 3（New iPad，设备标识 `iPad3,1`）、iOS 8.4.1、GBA4iOS 2.1 和 Xbox Wireless Controller（识别码 `045E:0B13`）。其他设备、系统版本和手柄固件尚未验证。

- 需要已越狱的设备、MobileSubstrate 和可安装 deb 的工具，例如 Filza。
- 请先确认 GBA4iOS 能打开游戏，且屏幕虚拟按键可用。安装包不含模拟器或游戏。
- 插件仅加载到 GBA4iOS，不控制主屏或系统设置。无需安装 FocusRemote、XBR Settings Helper 或 Xbox HID Test。

## 安装与升级

1. 下载 [01 版安装包](https://github.com/eicoky1988/GBA4iOS-Xbox-HID/releases/download/v01/GBAXboxHID_01-1_iphoneos-arm.deb)（[备用下载](https://raw.githubusercontent.com/eicoky1988/GBA4iOS-Xbox-HID/main/GBAXboxHID_01-1_iphoneos-arm.deb)），保存到 iPad 上 Filza 能访问的位置。
2. 双击 Home 键，在多任务界面上滑关闭 GBA4iOS。
3. 在 Filza 中点开安装包，选择「安装」。旧版可直接覆盖。若通过电脑传到媒体下载目录，请打开 `/var/mobile/Media/Downloads/`。
4. 安装完成后重新打开 GBA4iOS。通常无需重启 iPad。

已安装无提示版 `0.4-2` 的用户可以跳过升级。01 版只更新名称和版本号，安装包版本为 `01-1`。

## 连接与使用

1. 打开 iPad「设置 → 蓝牙」。首次配对时，打开手柄，按住顶部配对键直到 Xbox 灯快速闪烁，再在蓝牙列表中选择手柄。
2. 确认显示「已连接」，打开 GBA4iOS，触屏选择游戏。
3. 用方向键移动游戏菜单选项，按 A 确认。按中央的分享键，检查能否打开模拟器暂停菜单。

## 按键对照

| Xbox 手柄 | 游戏或模拟器功能 |
| --- | --- |
| 十字键 / 左摇杆 | 方向 |
| A / B | 分别对应 GBA 的 A / B |
| X、LB 或 LT | L |
| Y、RB 或 RT | R |
| View（双窗口） | Select |
| Menu（三横线）或 Xbox 圆标键 | Start |
| Share（中央向上箭头） | 打开模拟器暂停菜单 |

LT 和 RT 需扣过一半行程。没有分享键的手柄可使用屏幕上的 Menu。

## 常见问题

- **没有 Ready 提示**　01 版已移除状态文字。请在游戏中测试按键。
- **所有按键都没反应**　确认蓝牙已连接，彻底关闭并重新打开模拟器。若仍无反应，检查 MobileSubstrate 是否启用，以及模拟器的应用标识是否为 `com.rileytestut.GBA4iOS`。
- **L 或 R 没反应**　先在相同游戏场景点屏幕上的 L 或 R。若触屏也无反应，请换到明确使用该键的场景测试。

## 卸载

关闭 GBA4iOS，在 Cydia「已安装」中找到 **GBA4iOS Xbox HID**，选择「更改 → 卸载」并确认。重新打开模拟器即可。

## ☕ 请我喝杯咖啡

我想让抽屉里的老 iPad 再派上用场，最后把它变成了一台能用 Xbox 手柄玩的复古游戏机。

如果你的 iPad 也因此重新开机了，欢迎用微信扫一扫下方的赞赏码，请我喝杯咖啡。项目免费，赞赏随意。给仓库点一颗 Star 也是对我的支持。

<a href="assets/wechat.png"><img src="assets/wechat.png" width="360" alt="朱工不加班 · 微信赞赏码 / WeChat tip QR code"></a>
