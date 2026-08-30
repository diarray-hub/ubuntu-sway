#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
state_home=${XDG_STATE_HOME:-"$HOME/.local/state"}
backup_root="$state_home/ubuntu-rebuild/backups"
timestamp=$(date +%Y%m%d-%H%M%S)
backup_dir="$backup_root/$timestamp"
created_backup=false
keyboard_layout=

while (($#)); do
    case "$1" in
        --keyboard-layout)
            (($# >= 2)) || { printf '%s\n' '--keyboard-layout requires a value.' >&2; exit 2; }
            keyboard_layout=$2
            shift
            ;;
        --keyboard-layout=*) keyboard_layout=${1#*=} ;;
        *) printf 'Usage: %s [--keyboard-layout azerty|qwerty]\n' "$0" >&2; exit 2 ;;
    esac
    shift
done

mkdir -p "$config_home"

deploy_one() {
    local source=$1
    local target="$config_home/$(basename -- "$source")"

    if [[ -L $target ]] && [[ $(readlink -f -- "$target") == $(readlink -f -- "$source") ]]; then
        printf 'Already linked: %s\n' "$target"
        return
    fi

    if [[ -e $target || -L $target ]]; then
        if [[ $created_backup == false ]]; then
            mkdir -p "$backup_dir"
            created_backup=true
        fi
        printf 'Backing up: %s -> %s/\n' "$target" "$backup_dir"
        mv -- "$target" "$backup_dir/"
    fi

    ln -s -- "$source" "$target"
    printf 'Linked: %s -> %s\n' "$target" "$source"
}

for source in "$repo_dir"/config/*; do
    [[ -d $source ]] || continue
    deploy_one "$source"
done

profile_dir="$repo_dir/config/sway/input-profiles"
selection_dir="$config_home/ubuntu-rebuild"
selection_target="$selection_dir/sway-input.conf"

if [[ -z $keyboard_layout ]] && [[ -L $selection_target ]]; then
    selected_source=$(readlink -f -- "$selection_target")
    case "$selected_source" in
        "$profile_dir/azerty.conf") keyboard_layout=azerty ;;
        "$profile_dir/qwerty.conf") keyboard_layout=qwerty ;;
    esac
fi

[[ -n $keyboard_layout ]] || keyboard_layout=qwerty
case "$keyboard_layout" in
    azerty|fr) keyboard_layout=azerty ;;
    qwerty|us) keyboard_layout=qwerty ;;
    *) printf 'Unsupported keyboard layout: %s (use azerty or qwerty).\n' "$keyboard_layout" >&2; exit 2 ;;
esac

selected_source="$profile_dir/$keyboard_layout.conf"
mkdir -p "$selection_dir"

if [[ -L $selection_target ]] && [[ $(readlink -f -- "$selection_target") == $(readlink -f -- "$selected_source") ]]; then
    printf 'Keyboard layout already selected: %s\n' "$keyboard_layout"
else
    if [[ -e $selection_target || -L $selection_target ]]; then
        if [[ $created_backup == false ]]; then
            mkdir -p "$backup_dir"
            created_backup=true
        fi
        printf 'Backing up: %s -> %s/\n' "$selection_target" "$backup_dir"
        mv -- "$selection_target" "$backup_dir/"
    fi
    ln -s -- "$selected_source" "$selection_target"
    printf 'Selected keyboard layout: %s\n' "$keyboard_layout"
fi

background_profile_dir="$repo_dir/config/sway/background-profiles"
background_selection_target="$selection_dir/sway-background.conf"

if [[ -L $background_selection_target ]]; then
    selected_background=$(readlink -f -- "$background_selection_target")
    case "$selected_background" in
        "$background_profile_dir/solid.conf")
            printf 'Background profile already selected: solid fallback\n'
            ;;
        "$background_profile_dir/wallpaper.conf")
            printf 'Background profile already selected: wallpaper\n'
            ;;
        *) selected_background= ;;
    esac
else
    selected_background=
fi

if [[ -z $selected_background ]]; then
    if [[ -e $background_selection_target || -L $background_selection_target ]]; then
        if [[ $created_backup == false ]]; then
            mkdir -p "$backup_dir"
            created_backup=true
        fi
        printf 'Backing up: %s -> %s/\n' "$background_selection_target" "$backup_dir"
        mv -- "$background_selection_target" "$backup_dir/"
    fi
    ln -s -- "$background_profile_dir/solid.conf" "$background_selection_target"
    printf 'Selected background profile: solid fallback\n'
fi

if [[ -n ${SWAYSOCK-} ]] && command -v swaymsg >/dev/null 2>&1; then
    if swaymsg reload >/dev/null 2>&1; then
        printf 'Reloaded the active Sway configuration.\n'
    else
        printf 'Sway is active but could not be reloaded automatically. Use Super+Shift+c.\n'
    fi
fi

if [[ $created_backup == true ]]; then
    printf 'Previous configuration is recoverable from %s\n' "$backup_dir"
fi
