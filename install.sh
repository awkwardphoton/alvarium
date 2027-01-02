#!/usr/bin/env bash
# Alvarium bootstrap: on a fresh Arch install, gets Alvarium and sets it up.
#
#   ./install.sh [scripts/install options]
#
# Run from a checkout, it goes straight to scripts/install. Downloaded on its
# own, it first installs git and Python, clones Alvarium to ~/.config/alvarium (or
# $ALVARIUM_DIR) from $ALVARIUM_REPO, and then runs scripts/install from there.
# The clone is put on the newest release, which Settings › System update can then
# update. A checkout that is already there moves to the newest release too, or is
# updated with a fast-forward pull if it follows a branch. It is never reset, so
# local changes are kept.
#
# The repository is public, so the clone needs no sign-in.
#
# Options are passed on: --dry-run, --yes, --prefix DIR, --no-sudo,
# --with/--without PARTS, --restore FILE, --list (see scripts/install --help).
set -euo pipefail
repo="${ALVARIUM_REPO:-awkwardphoton/alvarium}"
dir="${ALVARIUM_DIR:-$HOME/.config/alvarium}"
dry_run=0
for argument in "$@"; do
    [[ "$argument" == --dry-run || "$argument" == --list || "$argument" == -h || "$argument" == --help ]] && dry_run=1
done

if (( EUID == 0 )); then
    echo "Run this as yourself, not root; it uses sudo where it must." >&2
    exit 1
fi

say() { printf '\033[1;36m==> %s\033[0m\n' "$*"; }
run() {
    printf '    $ %s\n' "$*"
    (( dry_run )) || "$@"
}

# Puts the clone in $dir on its newest release (vX.Y); without one it stays where it is.
newest_release() {
    local tag
    tag="$(git -C "$dir" tag --list 'v[0-9]*.[0-9]*' --sort=-v:refname 2>/dev/null | head -n1)"
    [[ -n "$tag" ]] || return 0
    say "Using release $tag"
    run git -C "$dir" -c advice.detachedHead=false checkout "$tag"
}

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || true)"
if [[ -n "$here" && -f "$here/shell.qml" && -x "$here/scripts/install" ]]; then
    dir="$here"
else
    if ! command -v pacman >/dev/null; then
        echo "Alvarium is set up for Arch Linux (pacman). Clone $repo and run scripts/install yourself." >&2
        exit 1
    fi
    missing=()
    command -v git >/dev/null || missing+=(git)
    command -v python3 >/dev/null || missing+=(python)
    command -v sudo >/dev/null || { echo "Install and set up sudo first (pacman -S sudo, then add yourself to wheel)." >&2; exit 1; }
    if (( ${#missing[@]} )); then
        say "Installing ${missing[*]}"
        run sudo pacman -S --needed "${missing[@]}"
    fi
    if [[ -d "$dir/.git" ]]; then
        say "Updating $dir"
        if git -C "$dir" symbolic-ref -q HEAD >/dev/null; then
            run git -C "$dir" pull --ff-only
        else
            run git -C "$dir" fetch --tags origin
            newest_release
        fi
    elif [[ -e "$dir" ]]; then
        echo "$dir exists but is not an Alvarium checkout. Move it aside, or set ALVARIUM_DIR." >&2
        exit 1
    else
        say "Cloning $repo to $dir"
        # owner/name means GitHub; anything else (a URL or a path) goes to git as it is.
        if [[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
            run git clone "https://github.com/$repo.git" "$dir"
        else
            run git clone "$repo" "$dir"
        fi
        newest_release
    fi
    if (( dry_run )) && [[ ! -x "$dir/scripts/install" ]]; then
        say "Dry run: would now run $dir/scripts/install $*"
        exit 0
    fi
fi
exec python3 "$dir/scripts/install" "$@"
