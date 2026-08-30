#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
graphical=false

usage() {
    cat <<'EOF'
Usage: ./scripts/configure-chrome.sh [--graphical]

Installs the repository-managed Chrome policy that restores the last browsing
session whenever the Chrome browser process starts.

  --graphical  Use Ubuntu's graphical authentication dialog instead of sudo.
EOF
}

while (($#)); do
    case "$1" in
        --graphical) graphical=true ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done

source_policy="$repo_dir/system/chrome/policies/managed/ubuntu-rebuild.json"
target_policy=/etc/opt/chrome/policies/managed/ubuntu-rebuild.json

if [[ -r $target_policy ]] && cmp --silent "$source_policy" "$target_policy"; then
    printf 'Chrome session restore is already configured.\n'
    exit 0
fi

if [[ $graphical == true ]]; then
    privilege=(pkexec)
else
    privilege=(sudo)
fi

"${privilege[@]}" install -D --mode=0644 "$source_policy" "$target_policy"
printf 'Installed Chrome session-restore policy: %s\n' "$target_policy"
printf 'Fully restart Chrome to apply it, then verify RestoreOnStartup at chrome://policy.\n'
