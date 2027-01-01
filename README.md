# GBA4iOS Xbox HID · 02 版

简体中文 · [English](README.en.md) · [☕ 赞赏](SUPPORT.md)

用 Xbox Wireless Controller 通过蓝牙连接 iPad 3（New iPad），在 GBA4iOS 中玩 GBA 游戏，并支持手柄震动反馈。按手柄中央的分享键可打开模拟器暂停菜单。游戏画面不显示手柄状态文字。

## 震动功能

| 操作 | 效果 |
| --- | --- |
| 按 **B** | 短震一次（约 60 毫秒），适合当攻击键 |
| 按 **LB / RB**，或把 **LT / RT** 扣过一半 | 中长震动（约 120 毫秒） |
| **A**、十字键、左摇杆 | 不震动 |
| 短按 **X** | 循环 4 档强度：关闭 → 轻 → 中 → 强 |
| 同时按 **Menu（三横线）+ Y** | 开启／关闭震动 |

说明：

- 档位切换和开关切换都用手柄震动反馈：X 切到关闭时短震 3 次，切到轻／中／强时对应震动 1／2／3 次；Menu+Y 打开时长震一次，关闭时短震两次。
- 按 Y 的同时，Start 不会传给游戏，避免组合键误触暂停。
- X 和 Y 不再映射为游戏的 L／R，游戏的 L／R 由 LB／RB／LT／RT 提供。
- 震动设置保存在内存里，彻底关闭模拟器后重新打开，会恢复默认的「开启、轻档」。
- 进阶：在 Filza 里创建文件 `/var/mobile/Documents/XboxRumble.off`，插件加载时默认关闭震动；删除该文件恢复默认开启。

## 兼容性与准备

已测试的组合为 iPad 3（New iPad，设备标识 `iPad3,1`）、iOS 8.4.1、GBA4iOS 2.1 和 Xbox Wireless Controller（识别码 `045E:0B13`）。其他设备、系统版本和手柄固件尚未验证。

- 需要已越狱的设备、MobileSubstrate 和可安装 deb 的工具，例如 Filza。
- 请先确认 GBA4iOS 能打开游戏，且屏幕虚拟按键可用。安装包不含模拟器或游戏。
- 插件只加载到 GBA4iOS（过滤器为 `com.rileytestut.GBA4iOS`），不注入 SpringBoard，不影响系统启动。
- 震动通过蓝牙 HID 输出报告发送（Report ID 3，共 9 字节），已在这台手柄上实测验证。

## 安装与升级

1. 下载 [02 版安装包](https://github.com/eicoky1988/GBA4iOS-Xbox-HID/releases/download/v02/GBAXboxHID_02-3_iphoneos-arm.deb)（[备用下载](https://raw.githubusercontent.com/eicoky1988/GBA4iOS-Xbox-HID/main/GBAXboxHID_02-3_iphoneos-arm.deb)），保存到 iPad 上 Filza 能访问的位置。
2. 双击 Home 键，在多任务界面上滑关闭 GBA4iOS。
3. 在 Filza 中点开安装包，选择「安装」。01 版可直接覆盖，包名相同。
4. 安装完成后重新打开 GBA4iOS。通常无需重启 iPad。

02-3 为最终版。02-1、02-2 为开发过程版本，已被 02-3 覆盖，无需单独安装。

## 连接与使用

1. 打开 iPad「设置 → 蓝牙」。首次配对时，打开手柄，按住顶部配对键直到 Xbox 灯快速闪烁，再在蓝牙列表中选择手柄。
2. 确认显示「已连接」，打开 GBA4iOS，触屏选择游戏。
3. 用方向键移动游戏菜单选项，按 A 确认。按中央的分享键，检查能否打开模拟器暂停菜单。
4. 按 X 调整震动强度，按 Menu+Y 开关震动。

## 按键对照

| Xbox 手柄 | 游戏或模拟器功能 |
| --- | --- |
| 十字键 / 左摇杆 | 方向 |
| A | GBA 的 A（不震动） |
| B | GBA 的 B（攻击短震） |
| LB / RB | GBA 的 L / R（中长震动） |
| LT / RT（扣过一半行程） | GBA 的 L / R（中长震动） |
| X | 调节震动强度（不传给游戏） |
| Y | 仅用于 Menu+Y 组合开关震动（不传给游戏） |
| View（双窗口） | Select |
| Menu（三横线）或 Xbox 圆标键 | Start |
| Share（中央向上箭头） | 打开模拟器暂停菜单 |

## 文件说明

| 文件 | 作用 |
| --- | --- |
| `GBAXboxHID.m` | 插件源码：手柄输入映射、震动控制、暂停菜单 |
| `GBAXboxHID.plist` | MobileSubstrate 过滤器，只加载到 GBA4iOS |
| `DEBIAN/control` | 安装包信息（包名 `com.xboxbridge.gba4iosxbox`、版本 02-3） |
| `package.py` | 打包脚本，生成 deb 安装包 |
| `make_stubs.py` | 生成编译用的系统框架桩文件 |
| `GBAXboxHID_02-3_iphoneos-arm.deb` | 可直接安装的最终安装包 |
| `SHA256SUMS.txt` | 安装包和主要文件的校验值 |
| `LICENSE` | MIT 许可证 |
| `SUPPORT.md`、`assets/wechat.png` | 赞赏说明与微信赞赏码 |

## 从源码编译

需要 macOS 和 Xcode 命令行工具，在项目根目录执行：

```sh
python3 make_stubs.py
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun --sdk iphoneos clang \
  -target armv7-apple-ios8.4.0 -fobjc-arc -Os -Wall -Werror \
  -Wno-deprecated-declarations -Wunguarded-availability \
  -c GBAXboxHID.m -o build/GBAXboxHID.o
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun ld -dylib \
  -arch armv7 -ios_version_min 8.4 -undefined dynamic_lookup \
  -install_name /Library/MobileSubstrate/DynamicLibraries/GBAXboxHID.dylib \
  -o build/GBAXboxHID.dylib build/GBAXboxHID.o build/stubs/*.dylib
python3 package.py
```

编译成功后会在根目录生成 `GBAXboxHID_02-3_iphoneos-arm.deb`。

## 常见问题

- **手柄不震动**　先按 Menu+Y 确认已开启（开启时长震一次），再按 X 确认不在「关闭」档。蓝牙断开重连后，需要彻底关闭并重新打开 GBA4iOS。
- **所有按键都没反应**　确认蓝牙已连接，彻底关闭并重新打开模拟器。若仍无反应，检查 MobileSubstrate 是否启用，以及模拟器的应用标识是否为 `com.rileytestut.GBA4iOS`。
- **L 或 R 没反应**　先在相同游戏场景点屏幕上的 L 或 R。若触屏也无反应，请换到明确使用该键的场景测试。
- **个别游戏声音断续**　这是 GBA4iOS 2.1 对部分游戏的音频兼容问题，01 版同样存在，与手柄插件和震动无关，画面流畅即可正常游玩。
- **没有状态文字**　02 版不显示任何画面提示，属于正常现象。

## 卸载

关闭 GBA4iOS，在 Cydia「已安装」中找到 **GBA4iOS Xbox HID**，选择「更改 → 卸载」并确认。重新打开模拟器即可。卸载插件不会删除模拟器里的游戏和存档。

## ☕ 请我喝杯咖啡

我想让抽屉里的老 iPad 再派上用场，最后把它变成了一台能用 Xbox 手柄玩的复古游戏机。

如果你的 iPad 也因此重新开机了，欢迎用微信扫一扫下方的赞赏码，请我喝杯咖啡。项目免费，赞赏随意。给仓库点一颗 Star 也是对我的支持。

<a href="assets/wechat.png"><img src="assets/wechat.png" width="360" alt="朱工不加班 · 微信赞赏码 / WeChat tip QR code"></a>
