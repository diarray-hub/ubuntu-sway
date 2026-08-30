# Ubuntu Rebuild

Reproducible configuration for a stable, keyboard-first Ubuntu workstation built
around Sway. GNOME remains installed as a fallback session.

The core bootstrap provides a complete daily desktop: networking, Bluetooth,
audio, brightness, media keys, notifications, clipboard history, screenshots,
locking, idle handling, authentication prompts, file management, external
displays, session controls, portals, and a system tray. A separate optional
appearance layer keeps visual preferences out of the essential installation.

## Install

Review the proposed package transaction without changing the machine:

```sh
./bootstrap.sh --dry-run
```

Install the Ubuntu packages and link the configuration into `~/.config`:

```sh
./bootstrap.sh
```

A fresh machine defaults to US QWERTY. Select French AZERTY explicitly when
needed; later runs without the option preserve that machine's selection:

```sh
./bootstrap.sh --keyboard-layout azerty
```

The deployer is safe to rerun. If a real file or directory already occupies a
managed path, it is moved to a timestamped directory under
`~/.local/state/ubuntu-rebuild/backups/` before the repository version is linked.

After installation, log out, choose **Sway** from GDM's session menu, and sign in.

Chrome session restore is intentionally separate from the workstation bootstrap.
Run it whenever Chrome is installed or you want to reapply the policy:

```sh
./scripts/configure-chrome.sh
```

From a graphical session, `./scripts/configure-chrome.sh --graphical` uses the
desktop authentication dialog instead of a terminal password prompt.

## Optional appearance

Install the Graphite & Sage typography and icon packages, select the default
architectural wallpaper, apply coherent GTK settings, and reload Sway:

```sh
./scripts/configure-appearance.sh
```

This script is intentionally not called by `bootstrap.sh`. It is safe to rerun,
preserves an existing wallpaper selection, and also supports graphical
authentication:

```sh
./scripts/configure-appearance.sh --graphical --wallpaper botanical
```

Switch among the four tracked 4K wallpapers at any time without reinstalling
anything:

```sh
./scripts/set-wallpaper.sh architecture
./scripts/set-wallpaper.sh botanical
./scripts/set-wallpaper.sh abstract
./scripts/set-wallpaper.sh sage
```

Enable the four-wallpaper automatic cycle with a user-level systemd timer:

```sh
./scripts/configure-wallpaper-rotation.sh
```

The first automatic change occurs one hour after the timer is activated, then it
advances hourly. The full cycle takes four hours, so every wallpaper appears
twice over eight hours. It is more appropriate than cron because it belongs to
the graphical user session and exposes its next run and history. Keeping its
first run away from login also avoids changing the display while Sway is still
starting. Manual selection remains available and becomes the current position
in the cycle. Inspect or disable it with:

```sh
./scripts/configure-wallpaper-rotation.sh --status
./scripts/configure-wallpaper-rotation.sh --disable
```

The exact image files, generation prompts, finalization method, and SHA-256
checksums live in `wallpapers/`. This makes the installed appearance independent
of download URLs or image-generation availability.

## Repository layout

- `packages/sway.txt` — Ubuntu package manifest
- `packages/appearance.txt` — optional typography and icon packages
- `config/` — source-of-truth user configuration, linked into `~/.config`
- `scripts/install-packages.sh` — package installation and simulation
- `scripts/deploy-config.sh` — idempotent configuration deployment
- `scripts/check.sh` — static and post-install validation
- `scripts/configure-appearance.sh` — optional Graphite & Sage setup
- `scripts/set-wallpaper.sh` — persistent wallpaper selector
- `scripts/configure-wallpaper-rotation.sh` — hourly user timer installer
- `systemd/user/` — tracked wallpaper rotation service and timer
- `wallpapers/` — four tracked 4K originals, prompts, and checksums
- `docs/first-session-checklist.md` — focused manual acceptance test

## Baseline shortcuts

The configuration deliberately follows familiar i3 conventions.

| Shortcut | Action |
| --- | --- |
| `Super+Return` | Open Foot |
| `Super+d` | Open Fuzzel |
| `Super+b` | Open the system's default web browser |
| `Super+Shift+q` | Close focused window |
| `Super+i/j/k/l` or arrows | Move focus |
| `Super+Shift+i/j/k/l` or arrows | Move window |
| `Super+1` … `Super+0` | Switch workspace 1 … 10 (physical number row on AZERTY too) |
| `Super+Shift+1` … `Super+Shift+0` | Move window to workspace (physical number row) |
| `Super+Shift+v` | Clipboard history |
| `Print` | Capture a selected region |
| `Super+Print` | Capture all outputs |
| `Super+Shift+e` | Lock/logout/power menu |
| `Super+Shift+c` | Reload Sway configuration |
| `Super+Shift+/_` | Move the focused window to the scratchpad |
| `Super+/_` | Show or hide a scratchpad window |

On French AZERTY, the scratchpad shortcuts use the physical `)`/`°` key
immediately to the right of `0`; it is the `-`/`_` key on QWERTY.

Laptop volume, microphone, brightness, and media keys are bound directly and
remain active while the screen is locked.

## Design notes

- Packages come from Ubuntu repositories; there are no PPAs or source builds.
- NetworkManager, PipeWire/WirePlumber, BlueZ, GDM, and GNOME are retained.
- MATE PolicyKit supplies authentication prompts because Ubuntu's legacy GNOME
  agent expects GNOME SessionManager and is not reliable in a standalone Sway
  session.
- Waybar supplies status, tray access, and entry points to network, Bluetooth,
  audio, display, and power controls.
- `xdg-desktop-portal-wlr` handles screenshots and screen sharing in Sway while
  the GTK portal handles general desktop integration.
- External displays work with Sway's normal hotplug behavior and can be arranged
  with Wdisplays. Kanshi is installed for later saved display profiles, once real
  monitor identities and desired layouts are known.
- Sway parses exactly one background rule at startup. Bootstrap selects a solid
  fallback; the optional appearance setup selects the wallpaper profile. The
  setup contains no graphics-vendor-specific settings.
- The touchpad uses natural scrolling: moving two fingers upward moves down the
  document, and moving them downward moves up the document.
- The bootstrap adds the installing user to the `video` group so `brightnessctl`
  can control the laptop panel without elevated privileges. A new group
  membership is fully effective after the next login.
- The optional `scripts/configure-chrome.sh` installs a system policy that
  restores the last browsing session when Chrome starts. It is deliberately not
  part of `bootstrap.sh`.
- The optional `scripts/configure-appearance.sh` installs Inter, JetBrains Mono,
  and Papirus, applies Graphite & Sage, and selects a checksum-verified tracked
  wallpaper. It is deliberately not part of `bootstrap.sh`.

## Reusing on another Ubuntu installation

Clone the repository to a stable location, run `./bootstrap.sh`, log out, and
select Sway. The scripts currently target Ubuntu 24.04 LTS package names and fail
early if a requested package is unavailable; this makes a future LTS migration
explicit rather than silently incomplete.
