#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
state_home=${XDG_STATE_HOME:-"$HOME/.local/state"}
unit_source="$repo_dir/systemd/user"
unit_target="$config_home/systemd/user"
bin_target="$HOME/.local/bin"
timer=ubuntu-rebuild-wallpaper-rotation.timer
mode=enable

usage() {
    cat <<'EOF'
Usage: ./scripts/configure-wallpaper-rotation.sh [--disable|--status]

With no option, install and enable the user-level timer. It advances the
checksum-verified four-wallpaper cycle once per hour. The first rotation is one
hour after activation, keeping wallpaper changes out of Sway startup.
EOF
}

if (($# > 1)); then
    usage >&2
    exit 2
fi

case "${1-}" in
    '') ;;
    --disable) mode=disable ;;
    --status) mode=status ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
esac

if [[ $mode == status ]]; then
    systemctl --user status "$timer" --no-pager || true
    exit 0
fi

if [[ $mode == disable ]]; then
    systemctl --user disable --now "$timer" 2>/dev/null || true
    printf 'Automatic wallpaper rotation disabled. Manual selection still works.\n'
    exit 0
fi

mkdir -p "$unit_target" "$bin_target"

link_managed() {
    local source=$1
    local target=$2

    if [[ -L $target ]] && [[ $(readlink -f -- "$target") == $(readlink -f -- "$source") ]]; then
        printf 'Already linked: %s\n' "$target"
        return
    fi

    if [[ -e $target || -L $target ]]; then
        backup_dir="$state_home/ubuntu-rebuild/backups/$(date +%Y%m%d-%H%M%S)"
        mkdir -p "$backup_dir"
        mv -- "$target" "$backup_dir/$(basename -- "$target")"
        printf 'Previous file is recoverable from %s\n' "$backup_dir"
    fi

    ln -s -- "$source" "$target"
    printf 'Linked: %s -> %s\n' "$target" "$source"
}

link_managed "$repo_dir/scripts/set-wallpaper.sh" "$bin_target/ubuntu-rebuild-set-wallpaper"
link_managed "$unit_source/ubuntu-rebuild-wallpaper-rotation.service" "$unit_target/ubuntu-rebuild-wallpaper-rotation.service"
link_managed "$unit_source/$timer" "$unit_target/$timer"

systemctl --user daemon-reload
systemctl --user enable "$timer"
systemctl --user restart "$timer"

printf '\nAutomatic wallpaper rotation enabled.\n'
systemctl --user list-timers "$timer" --all --no-pager
