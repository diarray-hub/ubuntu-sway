#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
manifest="$repo_dir/packages/appearance.txt"
dry_run=false
graphical=false
wallpaper=

usage() {
    cat <<'EOF'
Usage: ./scripts/configure-appearance.sh [OPTIONS]

  --wallpaper NAME  Select architecture, botanical, abstract, or sage.
                    Existing selections are preserved when omitted.
  --dry-run         Simulate package installation; make no changes.
  --graphical       Use graphical authentication instead of sudo.
EOF
}

while (($#)); do
    case "$1" in
        --dry-run) dry_run=true ;;
        --graphical) graphical=true ;;
        --wallpaper)
            (($# >= 2)) || { printf '%s\n' '--wallpaper requires a value.' >&2; exit 2; }
            wallpaper=$2
            shift
            ;;
        --wallpaper=*) wallpaper=${1#*=} ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

mapfile -t packages < <(sed -E 's/[[:space:]]*#.*$//' "$manifest" | awk 'NF { print $1 }')

missing=()
for package in "${packages[@]}"; do
    apt-cache show "$package" >/dev/null 2>&1 || missing+=("$package")
done

if ((${#missing[@]})); then
    printf 'These appearance packages are unavailable from the configured Ubuntu sources:\n' >&2
    printf '  %s\n' "${missing[@]}" >&2
    exit 1
fi

wallpaper_args=()
[[ -n $wallpaper ]] && wallpaper_args+=("$wallpaper")

if [[ $dry_run == true ]]; then
    apt-get --simulate install "${packages[@]}"
    printf '\nWould apply Graphite & Sage with wallpaper: %s\n' "${wallpaper:-current selection or architecture}"
    exit 0
fi

if [[ $graphical == true ]]; then
    privilege=(pkexec)
else
    privilege=(sudo)
fi

"${privilege[@]}" apt-get update
"${privilege[@]}" apt-get install --yes "${packages[@]}"

set_setting() {
    local schema=$1
    local key=$2
    local value=$3

    if [[ $(gsettings writable "$schema" "$key" 2>/dev/null || true) == true ]]; then
        gsettings set "$schema" "$key" "$value"
    fi
}

if command -v gsettings >/dev/null 2>&1; then
    set_setting org.gnome.desktop.interface color-scheme prefer-dark
    set_setting org.gnome.desktop.interface gtk-theme Adwaita-dark
    set_setting org.gnome.desktop.interface icon-theme Papirus-Dark
    set_setting org.gnome.desktop.interface font-name 'Inter 10'
    set_setting org.gnome.desktop.interface document-font-name 'Inter 10'
    set_setting org.gnome.desktop.interface monospace-font-name 'JetBrains Mono 11'
fi

"$repo_dir/scripts/set-wallpaper.sh" "${wallpaper_args[@]}"

if [[ -n ${SWAYSOCK-} ]] && command -v swaymsg >/dev/null 2>&1; then
    swaymsg reload >/dev/null
    swaymsg '[all] border pixel 1' >/dev/null
    command -v makoctl >/dev/null 2>&1 && makoctl reload >/dev/null 2>&1 || true
    pkill -x waybar 2>/dev/null || true
    swaymsg exec waybar >/dev/null
    printf 'Reloaded the active Sway appearance. Existing terminals use the new font on their next launch.\n'
fi

"$repo_dir/scripts/check.sh"
printf '\nGraphite & Sage appearance configured.\n'
