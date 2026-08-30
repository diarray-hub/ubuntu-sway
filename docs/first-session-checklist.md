# First Sway session checklist

Use this after logging into Sway from GDM. Work top to bottom so failures are easy
to isolate.

## Session and applications

- Waybar appears and workspaces change with `Super+1` and `Super+2`.
- `Super+Return` opens Foot; `Super+d` opens Fuzzel.
- Thunar, a browser, and a terminal launch from Fuzzel.
- `Super+Shift+q` closes a test window.
- `Super+b` opens the default browser.

## Hardware and services

- Volume up/down/mute keys change PipeWire volume.
- Brightness keys change the laptop panel brightness.
- Two-finger touchpad movement upward scrolls down the document; movement
  downward scrolls up.
- Play/pause, next, and previous keys control active media.
- Clicking Waybar audio opens Pavucontrol.
- Clicking network opens NetworkManager's connection editor; `nm-applet` is in
  the tray.
- Clicking Bluetooth opens Blueman; `blueman-applet` is in the tray.
- A privileged action produces a graphical authentication prompt.

## Desktop integration

- `Super+Shift+v` shows clipboard history after copying text.
- `Print` captures a selected region, copies it, and saves it under
  `Pictures/Screenshots`.
- Notifications appear (`notify-send 'Sway test' 'Notifications work'`).
- Thunar opens removable media and shows thumbnails.
- Wdisplays detects and arranges an attached external monitor.
- Browser screen sharing offers Sway outputs/windows through the desktop portal.

## Lock, idle, and power

- `Super+Shift+e` opens the power menu; test **Lock** first.
- The lock screen accepts the normal account password.
- The screen locks after 10 minutes idle, powers displays down after 15 minutes,
  and suspends after 30 minutes. Moving the pointer or pressing a key restores a
  powered-down display.
- Closing the laptop lid follows the existing systemd-logind policy.

Record any hardware-specific mismatch before adding appearance changes. Monitor
names from `swaymsg -t get_outputs` can later be used to create Kanshi profiles.

## Appearance tuning
Once you have tested that all these minimal desktop utilities function normally, feel free to customize your Sway desktop's look with `scripts/configure-appearance.sh`. The default theme in this repository is minimalist and elegant.
