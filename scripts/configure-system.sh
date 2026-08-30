#!/usr/bin/env bash
set -euo pipefail

graphical=false

if [[ ${1-} == --graphical ]]; then
    graphical=true
elif (($#)); then
    printf 'Usage: %s [--graphical]\n' "$0" >&2
    exit 2
fi

if [[ $graphical == true ]]; then
    privilege=(pkexec)
else
    privilege=(sudo)
fi

target_user=$(id -un)

if ! getent group video >/dev/null; then
    printf 'The video group does not exist; cannot configure brightness access.\n' >&2
    exit 1
fi

if id -nG "$target_user" | tr ' ' '\n' | grep -qx video; then
    printf 'Brightness access group already configured for %s.\n' "$target_user"
else
    "${privilege[@]}" usermod --append --groups video "$target_user"
    printf 'Added %s to the video group for persistent brightness access.\n' "$target_user"
fi

# Make the current login usable immediately when sysfs supports ACLs. This is
# only a bridge; group membership supplies persistent access after next login.
if ! id -nG | tr ' ' '\n' | grep -qx video; then
    for brightness_file in /sys/class/backlight/*/brightness; do
        [[ -e $brightness_file ]] || continue
        if ! "${privilege[@]}" setfacl --modify "user:$target_user:rw" "$brightness_file"; then
            printf 'Current-session ACL unsupported for %s; log out and back in once.\n' "$brightness_file"
        fi
    done
fi
