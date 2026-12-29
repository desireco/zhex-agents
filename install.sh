#!/bin/sh
# Build ticket.zhex, lead.zhex, look.zhex, write.zhex and the tools zhex-edit,
# zhex-show and zhex-same as native programs and move them into ~/.local/bin or
# the folder given as the first argument.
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

# The agents, and the small programs our own agent works with.
programs="ticket lead look write zhex-edit zhex-show zhex-same"
for name in $programs; do
    case $name in
        zhex-*) source=$here/tools/${name#zhex-}.zhex ;;
        *) source=$here/src/$name.zhex ;;
    esac
    "$zhex" compile --target=native -o "$tmp/$name" "$source"
    chmod 755 "$tmp/$name/$name"
done
for name in $programs; do
    mv "$tmp/$name/$name" "$target/$name"
done

cp "$here/tools/claude.sh" "$tmp/zhex-claude"
chmod 755 "$tmp/zhex-claude"
mv "$tmp/zhex-claude" "$target/zhex-claude"
