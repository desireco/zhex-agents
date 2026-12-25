#!/bin/sh
# Build ticket.zhex, lead.zhex, look.zhex and write.zhex as native programs and
# move them into ~/.local/bin or the folder given as the first argument.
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

for name in ticket lead look write; do
    "$zhex" compile --target=native -o "$tmp/$name" "$here/$name.zhex"
    chmod 755 "$tmp/$name/$name"
done
for name in ticket lead look write; do
    mv "$tmp/$name/$name" "$target/$name"
done
