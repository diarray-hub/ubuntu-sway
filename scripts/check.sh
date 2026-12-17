#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
failed=false

report_failure() {
    printf 'FAIL: %s\n' "$1" >&2
    failed=true
}

printf 'Checking shell scripts...\n'
while IFS= read -r -d '' script; do
    bash -n "$script" || report_failure "invalid shell syntax in $script"
done < <(find "$repo_dir" -type f \( -name '*.sh' -o -path '*/sway/scripts/*' \) -print0)

printf 'Checking Waybar JSON...\n'
if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$repo_dir/config/waybar/config.jsonc" >/dev/null \
        || report_failure 'invalid Waybar JSON'
else
    printf 'SKIP: python3 is unavailable; Waybar JSON was not parsed.\n'
fi

printf 'Checking Chrome policy JSON...\n'
if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$repo_dir/system/chrome/policies/managed/ubuntu-rebuild.json" >/dev/null \
        || report_failure 'invalid Chrome policy JSON'
fi

if command -v foot >/dev/null 2>&1; then
    printf 'Checking Foot configuration...\n'
    foot --check-config --config="$repo_dir/config/foot/foot.ini" \
        || report_failure 'Foot rejected the configuration'
fi


if command -v fuzzel >/dev/null 2>&1; then
    printf 'Checking Fuzzel configuration...\n'
    if [[ -n ${SWAYSOCK:-} ]]; then
        fuzzel_errors=$(printf '' | fuzzel \
            --config="$repo_dir/config/fuzzel/fuzzel.ini" \
            --dmenu --no-run-if-empty --log-level=error 2>&1 || true)
        if [[ -n $fuzzel_errors ]]; then
            printf '%s\n' "$fuzzel_errors" >&2
            report_failure 'Fuzzel rejected the configuration'
        fi
    else
        printf 'SKIP: No active Sway session; Fuzzel runtime validation is deferred.\n'
    fi
fi
printf 'Checking package availability...\n'

for manifest in "$repo_dir/packages/sway.txt" "$repo_dir/packages/appearance.txt"; do
    while read -r package; do
        apt-cache show "$package" >/dev/null 2>&1 \
            || report_failure "Ubuntu package is unavailable: $package"
    done < <(sed -E 's/[[:space:]]*#.*$//' "$manifest" | awk 'NF { print $1 }')
done

printf 'Checking wallpaper integrity...\n'
if ! (cd "$repo_dir/wallpapers" && sha256sum --check SHA256SUMS --quiet); then
    report_failure 'wallpaper checksum verification failed'
fi

if command -v systemd-analyze >/dev/null 2>&1; then
    printf 'Checking wallpaper rotation units...\n'
    systemd-analyze verify \
        "$repo_dir/systemd/user/ubuntu-rebuild-wallpaper-rotation.service" \
        "$repo_dir/systemd/user/ubuntu-rebuild-wallpaper-rotation.timer" \
        || report_failure 'systemd rejected the wallpaper rotation units'
fi

if command -v sway >/dev/null 2>&1; then
    printf 'Checking Sway configuration...\n'
    validation_runtime=$(mktemp -d)
    chmod 700 "$validation_runtime"
    if ! XDG_RUNTIME_DIR="$validation_runtime" WLR_BACKENDS=headless WLR_RENDERER=pixman \
        sway --validate --config "$repo_dir/config/sway/config"; then
        report_failure 'Sway rejected the configuration'
    fi
    rmdir "$validation_runtime" 2>/dev/null || true
else
    printf 'SKIP: Sway is not installed; compositor validation is unavailable.\n'
fi

if [[ -L ${XDG_CONFIG_HOME:-"$HOME/.config"}/ubuntu-rebuild/sway-input.conf ]]; then
    selected_input=$(readlink -f -- "${XDG_CONFIG_HOME:-"$HOME/.config"}/ubuntu-rebuild/sway-input.conf")
    case "$selected_input" in
        "$repo_dir/config/sway/input-profiles/azerty.conf"|"$repo_dir/config/sway/input-profiles/qwerty.conf") ;;
        *) report_failure 'selected keyboard profile does not belong to this repository' ;;
    esac
fi

if [[ -L ${XDG_CONFIG_HOME:-"$HOME/.config"}/ubuntu-rebuild/sway-background.conf ]]; then
    selected_background=$(readlink -f -- "${XDG_CONFIG_HOME:-"$HOME/.config"}/ubuntu-rebuild/sway-background.conf")
    case "$selected_background" in
        "$repo_dir/config/sway/background-profiles/solid.conf"|"$repo_dir/config/sway/background-profiles/wallpaper.conf") ;;
        *) report_failure 'selected background profile does not belong to this repository' ;;
    esac
fi

if [[ $failed == true ]]; then
    exit 1
fi

printf 'All available checks passed.\n'
