#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
manifest="$repo_dir/packages/sway.txt"
dry_run=false
graphical=false

while (($#)); do
    case "$1" in
        --dry-run) dry_run=true ;;
        --graphical) graphical=true ;;
        *) printf 'Usage: %s [--dry-run] [--graphical]\n' "$0" >&2; exit 2 ;;
    esac
    shift
done

mapfile -t packages < <(sed -E 's/[[:space:]]*#.*$//' "$manifest" | awk 'NF { print $1 }')

if ((${#packages[@]} == 0)); then
    printf 'No packages found in %s\n' "$manifest" >&2
    exit 1
fi

missing=()
for package in "${packages[@]}"; do
    if ! apt-cache show "$package" >/dev/null 2>&1; then
        missing+=("$package")
    fi
done

if ((${#missing[@]})); then
    printf 'These packages are unavailable from the configured Ubuntu sources:\n' >&2
    printf '  %s\n' "${missing[@]}" >&2
    exit 1
fi

printf 'Package manifest: %s packages\n' "${#packages[@]}"

if [[ $dry_run == true ]]; then
    apt-get --simulate install "${packages[@]}"
    exit 0
fi

if [[ $graphical == true ]]; then
    privilege=(pkexec)
else
    privilege=(sudo)
fi

"${privilege[@]}" apt-get update
"${privilege[@]}" apt-get install --yes "${packages[@]}"
