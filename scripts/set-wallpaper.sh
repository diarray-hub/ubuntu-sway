#!/usr/bin/env bash
set -euo pipefail

script_path=$(readlink -f -- "${BASH_SOURCE[0]}")
repo_dir=$(cd -- "$(dirname -- "$script_path")/.." && pwd)
wallpaper_dir="$repo_dir/wallpapers"
config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
state_home=${XDG_STATE_HOME:-"$HOME/.local/state"}
selection_dir="$config_home/ubuntu-rebuild"
selection_target="$selection_dir/wallpaper"
background_profile="$repo_dir/config/sway/background-profiles/wallpaper.conf"
background_selection_target="$selection_dir/sway-background.conf"
requested=

usage() {
    cat <<'EOF'
Usage: ./scripts/set-wallpaper.sh [WALLPAPER]

Wallpapers:
  architecture  Misty architectural landscape (default)
  botanical     Dark stone and botanical still life
  abstract      Graphite and sage mineral field
  sage          Naruto and Jiraiya in quiet Sage Mode meditation

With no argument, the current selection is preserved; a machine without a
selection uses architecture. Use --next to advance through the four-wallpaper
cycle or --list to show the tracked filenames.
EOF
}

if (($# > 1)); then
    usage >&2
    exit 2
fi

case "${1-}" in
    '') ;;
    --next) requested=next ;;
    --list)
        printf '%s\n' mist-architecture stone-botanical mineral-field sage-mentors
        exit 0
        ;;
    -h|--help)
        usage
        exit 0
        ;;
    *) requested=$1 ;;
esac

cycle=(sage-mentors.jpg stone-botanical.jpg mineral-field.jpg mist-architecture.jpg)

if [[ $requested == next ]]; then
    current=
    [[ -L $selection_target ]] && current=$(basename -- "$(readlink -f -- "$selection_target")")
    wallpaper_name=${cycle[0]}

    for index in "${!cycle[@]}"; do
        if [[ ${cycle[$index]} == "$current" ]]; then
            next_index=$(( (index + 1) % ${#cycle[@]} ))
            wallpaper_name=${cycle[$next_index]}
            break
        fi
    done

    requested=$wallpaper_name
fi

if [[ -z $requested ]] && [[ -L $selection_target ]]; then
    requested=$(basename -- "$(readlink -f -- "$selection_target")")
    requested=${requested%.jpg}
fi

[[ -n $requested ]] || requested=architecture

case "$requested" in
    architecture|mist-architecture|mist-architecture.jpg)
        wallpaper_name=mist-architecture.jpg
        ;;
    botanical|stone-botanical|stone-botanical.jpg)
        wallpaper_name=stone-botanical.jpg
        ;;
    abstract|mineral-field|mineral-field.jpg)
        wallpaper_name=mineral-field.jpg
        ;;
    sage|naruto|sage-mentors|sage-mentors.jpg)
        wallpaper_name=sage-mentors.jpg
        ;;
    *)
        printf 'Unknown wallpaper: %s\n' "$requested" >&2
        usage >&2
        exit 2
        ;;
esac

wallpaper="$wallpaper_dir/$wallpaper_name"
[[ -f $wallpaper ]] || { printf 'Missing wallpaper: %s\n' "$wallpaper" >&2; exit 1; }

if ! (cd "$wallpaper_dir" && sha256sum --check SHA256SUMS --quiet); then
    printf 'Wallpaper verification failed; refusing to use modified assets.\n' >&2
    exit 1
fi

mkdir -p "$selection_dir"

if [[ -e $selection_target ]] && [[ ! -L $selection_target ]]; then
    backup_dir="$state_home/ubuntu-rebuild/backups/$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$backup_dir"
    mv -- "$selection_target" "$backup_dir/wallpaper"
    printf 'Previous wallpaper selection is recoverable from %s\n' "$backup_dir"
fi

if [[ -L $selection_target ]] && [[ $(readlink -f -- "$selection_target") == $(readlink -f -- "$wallpaper") ]]; then
    printf 'Wallpaper already selected: %s\n' "$wallpaper_name"
else
    ln -sfn -- "$wallpaper" "$selection_target"
    printf 'Selected wallpaper: %s\n' "$wallpaper_name"
fi

if [[ -L $background_selection_target ]] && [[ $(readlink -f -- "$background_selection_target") == $(readlink -f -- "$background_profile") ]]; then
    printf 'Background profile already selected: wallpaper\n'
else
    if [[ -e $background_selection_target || -L $background_selection_target ]]; then
        backup_dir="$state_home/ubuntu-rebuild/backups/$(date +%Y%m%d-%H%M%S)"
        mkdir -p "$backup_dir"
        mv -- "$background_selection_target" "$backup_dir/sway-background.conf"
        printf 'Previous background profile is recoverable from %s\n' "$backup_dir"
    fi
    ln -s -- "$background_profile" "$background_selection_target"
    printf 'Selected background profile: wallpaper\n'
fi

if command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.background picture-uri "file://$selection_target" 2>/dev/null || true
    gsettings set org.gnome.desktop.background picture-uri-dark "file://$selection_target" 2>/dev/null || true
fi

if [[ -n ${SWAYSOCK-} ]] && command -v swaymsg >/dev/null 2>&1; then
    if swaymsg output '*' bg "$selection_target" fill >/dev/null 2>&1; then
        printf 'Applied wallpaper to the active Sway session.\n'
    else
        printf 'Wallpaper selection saved; the active Sway session was unavailable.\n'
    fi
fi
