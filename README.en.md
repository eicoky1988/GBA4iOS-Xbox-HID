# GBA4iOS Xbox HID · Version 02

[简体中文](README.md) · English · [☕ Support](SUPPORT.md)

Play GBA games in GBA4iOS on an iPad 3 (New iPad) with an Xbox Wireless Controller over Bluetooth, with controller rumble feedback. Press the Share button in the middle of the controller to open the emulator pause menu. No status text is drawn on the game screen.

## Rumble

| Action | Effect |
| --- | --- |
| Press **B** | Short pulse (about 60 ms), intended as the attack button |
| Press **LB / RB**, or pull **LT / RT** past half travel | Medium pulse (about 120 ms) |
| **A**, D-pad, left stick | No rumble |
| Tap **X** | Cycle 4 strength levels: off → light → medium → strong |
| Hold **Menu (Start) + Y** together | Toggle rumble on/off |

Notes:

- Level changes and toggles are confirmed by rumble: turning rumble off with X gives 3 short pulses, and light / medium / strong give 1 / 2 / 3 pulses. Menu+Y gives one long pulse when enabled and two short pulses when disabled.
- While Y is held, Start is withheld from the game so the combo does not pause the game.
- X and Y no longer act as GBA L/R. The game's L/R comes from LB/RB/LT/RT.
- Rumble settings live in memory. Fully closing and reopening the emulator restores the defaults (on, light level).
- Advanced: create the file `/var/mobile/Documents/XboxRumble.off` with Filza to make the plugin start with rumble disabled; delete the file to restore the default.

## Compatibility and prerequisites

The tested combination is iPad 3 (New iPad, device identifier `iPad3,1`), iOS 8.4.1, GBA4iOS 2.1, and Xbox Wireless Controller (IDs `045E:0B13`). Other devices, system versions, and controller firmware are unverified.

- Requires a jailbroken device with MobileSubstrate and a deb installer such as Filza.
- Make sure GBA4iOS can open games and the on-screen buttons work. The package contains neither the emulator nor games.
- The tweak loads only into GBA4iOS (filter `com.rileytestut.GBA4iOS`). It does not inject SpringBoard and does not affect system boot.
- Rumble uses a Bluetooth HID output report (Report ID 3, 9 bytes), verified on the tested controller.

## Install and upgrade

1. Download the [version 02 package](https://github.com/eicoky1988/GBA4iOS-Xbox-HID/releases/download/v02/GBAXboxHID_02-3_iphoneos-arm.deb) ([mirror](https://raw.githubusercontent.com/eicoky1988/GBA4iOS-Xbox-HID/main/GBAXboxHID_02-3_iphoneos-arm.deb)) and save it where Filza can reach it on the iPad.
2. Double-press Home and swipe GBA4iOS away to close it completely.
3. Open the package in Filza and choose Install. Version 01 can be upgraded in place (same package name).
4. Reopen GBA4iOS. A device reboot is normally not required.

02-3 is the final build. 02-1 and 02-2 were development builds superseded by 02-3 and do not need to be installed separately.

## Pairing and usage

1. Open iPad Settings → Bluetooth. For first pairing, hold the pairing button on top of the controller until the Xbox light flashes quickly, then select the controller in the list.
2. Once connected, open GBA4iOS and pick a game with the touch screen.
3. Use the D-pad in game menus and press A to confirm. Press the middle Share button to check the emulator pause menu.
4. Tap X to change rumble strength; hold Menu+Y to toggle rumble.

## Button map

| Xbox controller | Game or emulator action |
| --- | --- |
| D-pad / left stick | Direction |
| A | GBA A (no rumble) |
| B | GBA B (attack pulse) |
| LB / RB | GBA L / R (medium pulse) |
| LT / RT (past half travel) | GBA L / R (medium pulse) |
| X | Change rumble strength (not sent to the game) |
| Y | Only used in the Menu+Y rumble toggle (not sent to the game) |
| View (two windows) | Select |
| Menu (three lines) or Xbox guide button | Start |
| Share (up arrow, middle) | Open the emulator pause menu |

## File overview

| File | Purpose |
| --- | --- |
| `GBAXboxHID.m` | Tweak source: controller input mapping, rumble control, pause menu |
| `GBAXboxHID.plist` | MobileSubstrate filter; loads only into GBA4iOS |
| `DEBIAN/control` | Package metadata (name `com.xboxbridge.gba4iosxbox`, version 02-3) |
| `package.py` | Packaging script that builds the deb |
| `make_stubs.py` | Generates stub frameworks used for linking |
| `GBAXboxHID_02-3_iphoneos-arm.deb` | Ready-to-install final package |
| `SHA256SUMS.txt` | Checksums for the package and key files |
| `LICENSE` | MIT license |
| `SUPPORT.md`, `assets/wechat.png` | Support note and WeChat tip QR code |

## Building from source

Requires macOS with the Xcode command line tools. From the project root:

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

A successful build produces `GBAXboxHID_02-3_iphoneos-arm.deb` in the project root.

## Troubleshooting

- **No rumble**　Hold Menu+Y to confirm rumble is on (one long pulse), then tap X to make sure the level is not off. After the controller reconnects over Bluetooth, fully close and reopen GBA4iOS.
- **No buttons respond**　Confirm Bluetooth is connected and fully close and reopen the emulator. If it still fails, check that MobileSubstrate is enabled and the app identifier is `com.rileytestut.GBA4iOS`.
- **L or R not working**　Tap the on-screen L or R in the same scene first. If touch also fails, test in a scene that clearly uses those buttons.
- **Crackling audio in some games**　This is a GBA4iOS 2.1 audio compatibility issue that also exists in version 01. It is unrelated to the tweak or rumble; as long as the video is smooth, the game is fine.
- **No status text**　Version 02 draws no on-screen overlay by design.

## Uninstall

Close GBA4iOS, open Cydia → Installed, find **GBA4iOS Xbox HID**, choose Modify → Remove, and confirm. Reopen the emulator afterwards. Uninstalling the tweak does not delete games or save data.

## ☕ Buy me a coffee

I wanted to give the old iPad in my drawer a second life. Now it's a retro console I can play with an Xbox controller.

If this project got your iPad out of the drawer too, you can scan the code below with WeChat to buy me a coffee. The project is free and tips are optional. A star on GitHub is always welcome.

<a href="assets/wechat.png"><img src="assets/wechat.png" width="360" alt="WeChat tip QR code"></a>
