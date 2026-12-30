# Mac Awake

Mac Awake is a small macOS menu bar app that keeps your Mac awake with the lid closed for a limited time: 5, 30, 60, 180, or 360 minutes, or a custom number of minutes.

![Mac Awake menu bar menu](docs/assets/mac-awake-menu.png)

## Use

1. Open Mac Awake.
2. Choose `5 minutes`, `30 minutes`, `60 minutes`, `180 minutes`, or `360 minutes` from the menu bar.
3. For any other length, choose `Custom…` and enter a whole number of minutes from 1 to 720 (12 hours).
4. Click the active duration again to cancel early.
5. Quit Mac Awake to restore normal sleep behavior before exit.

## Installation

No signed release is available yet. Install from source with:

```sh
curl -fsSL https://raw.githubusercontent.com/alexanderkreidich/mac-awake/main/scripts/install.sh | /bin/bash
```

This builds Mac Awake, installs `MacAwake.app` in `/Applications`, installs the development helper, configures the installed app to open at login for your user account, and opens it. After installation, you can also launch Mac Awake from Applications or Launchpad. It requires Xcode and an administrator password.

## Updating

Run the installation command again. It replaces both the app and the helper. The app and the helper check timer lengths separately, so a helper from an older version rejects the 180-minute, 360-minute, and custom timers until you reinstall.

## Uninstallation

To uninstall Mac Awake and restore normal sleep behavior:

```sh
launchctl bootout "gui/$UID/com.sasha.MacAwake.LoginAgent" 2>/dev/null || true
pkill -x MacAwake 2>/dev/null || true
sudo pmset -a disablesleep 0
sudo launchctl bootout "system/com.sasha.MacAwakeHelper" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/com.sasha.MacAwake.LoginAgent.plist"
sudo rm -rf "/Applications/MacAwake.app" "/Library/PrivilegedHelperTools/com.sasha.MacAwakeHelper" "/Library/LaunchDaemons/com.sasha.MacAwakeHelper.plist" "/Library/Application Support/Mac Awake"
```

## Safety

Keeping a closed Mac awake can trap heat and drain battery. The longer the timer, the higher the risk. Use Mac Awake only when the Mac has ventilation and enough power, and never leave it running in a bag. Timers are limited to 12 hours, but that limit does not protect against overheating or a drained battery.

If normal sleep is not restored, run:

```sh
sudo pmset -a disablesleep 0
```
