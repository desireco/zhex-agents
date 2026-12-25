#!/bin/sh
# Build ticket.zhex as one native program and move it into ~/.local/bin or the
# folder given as the first argument.
set -eu

if [ "$#" -gt 1 ]; then
    echo "usage: install.sh [folder]" >&2
    exit 1
fi

here=$(CDPATH= cd "$(dirname "$0")" && pwd)
target=${1:-"$HOME/.local/bin"}
zhex=${ZHEX:-zhex}

mkdir -p "$target"
tmp=$(mktemp -d "$target/.ticket-install.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

"$zhex" compile --target=native -o "$tmp/ticket" "$here/ticket.zhex"
chmod 755 "$tmp/ticket/ticket"
mv "$tmp/ticket/ticket" "$target/ticket"
