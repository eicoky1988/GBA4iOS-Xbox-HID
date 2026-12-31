# GBA4iOS Xbox HID · Version 01

[简体中文](README.md) · English · [☕ Support](SUPPORT.md)

Play Game Boy Advance games on an iPad with an Xbox Wireless Controller over Bluetooth. Press Share to open the GBA4iOS pause menu. No controller status text appears over the game.

## Compatibility

Tested on an iPad 3 (New iPad, `iPad3,1`) running iOS 8.4.1 with GBA4iOS 2.1 and an Xbox Wireless Controller (`045E:0B13`). Other devices, OS versions and controller firmware remain untested.

- You need a jailbroken iPad, MobileSubstrate and a tool such as Filza to install Debian packages.
- Check that your game runs and the on-screen controls work first. The package includes neither the emulator nor any games.
- The tweak loads only in GBA4iOS. It does not control the Home Screen or Settings. You can skip FocusRemote, XBR Settings Helper and Xbox HID Test.

## Install or upgrade

1. [Download version 01](https://github.com/eicoky1988/GBA4iOS-Xbox-HID/releases/download/v01/GBAXboxHID_01-1_iphoneos-arm.deb) ([mirror](https://raw.githubusercontent.com/eicoky1988/GBA4iOS-Xbox-HID/main/GBAXboxHID_01-1_iphoneos-arm.deb)). Save the file somewhere Filza can access.
2. Double-click Home and swipe up on GBA4iOS to close it.
3. Open the package in Filza and tap **Install**. You can install over an earlier version. If you transferred it to the media Downloads folder, look in `/var/mobile/Media/Downloads/`.
4. Reopen GBA4iOS. A reboot is usually unnecessary.

Already running `0.4-2` without the overlay? You can skip this update. Package `01-1` changes only the name and version.

## Connect and play

1. Open **Settings → Bluetooth**. For first-time pairing, turn on the controller and hold the Pair button on top until the Xbox light flashes rapidly. Select the controller on the iPad.
2. Once connected, open GBA4iOS and tap a game.
3. Try the D-pad and A in the game menu. Press Share to open the emulator’s pause menu.

## Controls

| Xbox Wireless Controller | GBA4iOS |
| --- | --- |
| D-pad or left stick | Move |
| A / B | A / B |
| X, LB or LT | L |
| Y, RB or RT | R |
| View (overlapping windows) | Select |
| Menu (three lines) or Xbox logo | Start |
| Share (up arrow) | Emulator pause menu |

Pull LT or RT past halfway. If your controller has no Share button, tap Menu on the screen.

## Troubleshooting

- **No Ready message?** Version 01 removes the overlay. Test the buttons in a game.
- **No response?** Check Bluetooth, close GBA4iOS completely and reopen it. Verify that MobileSubstrate is enabled and the app’s bundle ID is `com.rileytestut.GBA4iOS`.
- **L or R seems inactive?** Try the on-screen button in the same scene. If neither works, try a scene that uses that button.

## Uninstall

Close GBA4iOS. In Cydia, open **Installed → GBA4iOS Xbox HID → Modify → Remove**, confirm and reopen the emulator.

## ☕ Buy me a coffee

I wanted to give the old iPad in my drawer a second life. Now it’s a retro console I can play with an Xbox controller.

If this project got your iPad out of the drawer too, you can scan the code below with WeChat to buy me a coffee. The project is free and tips are optional. A star on GitHub is always welcome.

<a href="assets/wechat.png"><img src="assets/wechat.png" width="360" alt="朱工不加班 · 微信赞赏码 / WeChat tip QR code"></a>
