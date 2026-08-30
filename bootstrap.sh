#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
dry_run=false
skip_packages=false
skip_system=false
graphical=false
keyboard_layout=

usage() {
    cat <<'EOF'
Usage: ./bootstrap.sh [OPTIONS]

  --keyboard-layout LAYOUT  Select azerty or qwerty for this machine.
                            A new machine defaults to qwerty; an existing
                            machine keeps its prior selection when omitted.
  --dry-run                 Simulate package installation; make no changes.
  --skip-packages           Configure and deploy without installing packages.
  --skip-system             Skip hardware-access group configuration.
  --graphical               Use Ubuntu graphical authentication instead of sudo.
EOF
}

while (($#)); do
    case "$1" in
        --dry-run) dry_run=true ;;
        --skip-packages) skip_packages=true ;;
        --skip-system) skip_system=true ;;
        --graphical) graphical=true ;;
        --keyboard-layout)
            (($# >= 2)) || { printf '%s\n' '--keyboard-layout requires a value.' >&2; exit 2; }
            keyboard_layout=$2
            shift
            ;;
        --keyboard-layout=*) keyboard_layout=${1#*=} ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

if [[ -n $keyboard_layout ]]; then
    case "$keyboard_layout" in
        azerty|fr) keyboard_layout=azerty ;;
        qwerty|us) keyboard_layout=qwerty ;;
        *) printf 'Unsupported keyboard layout: %s (use azerty or qwerty).\n' "$keyboard_layout" >&2; exit 2 ;;
    esac
fi

if [[ $dry_run == true ]]; then
    "$repo_dir/scripts/install-packages.sh" --dry-run
    if [[ -n $keyboard_layout ]]; then
        printf 'Requested keyboard layout: %s (no change in dry-run mode)\n' "$keyboard_layout"
    fi
    exit 0
fi

if [[ $skip_packages == false ]]; then
    package_args=()
    [[ $graphical == true ]] && package_args+=(--graphical)
    "$repo_dir/scripts/install-packages.sh" "${package_args[@]}"
fi

if [[ $skip_system == false ]]; then
    system_args=()
    [[ $graphical == true ]] && system_args+=(--graphical)
    "$repo_dir/scripts/configure-system.sh" "${system_args[@]}"
fi

deploy_args=()
[[ -n $keyboard_layout ]] && deploy_args+=(--keyboard-layout "$keyboard_layout")
"$repo_dir/scripts/deploy-config.sh" "${deploy_args[@]}"
"$repo_dir/scripts/check.sh"

printf '\nBootstrap complete. Log out and select Sway from the session menu.\n'
