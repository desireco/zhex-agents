#!/bin/sh
# Everything a change has to pass: the format, every test file and the examples
# in the comments. JOBS of them run at a time, by default
# half as many as the machine has processors, and at least 4. ZHEX names the
# zhex to use. The end of the log gives the number of tests.
set -u
cd "$(dirname "$0")" || exit 1
ZHEX=${ZHEX:-zhex}
export ZHEX
logs=$(mktemp -d) || exit 1
trap 'rm -r "$logs"' EXIT
# What the tests use is not the owner's: keep it out of the usage file.
ZHEX_USAGE_DIR=$logs/usage
export ZHEX_USAGE_DIR
# Nor do they wait for the checks of a run that goes on beside them.
unset TICKET_CHECKS_LOCK
failed=0
half=$(($(nproc) / 2))
[ "$half" -ge 4 ] || half=4

"$ZHEX" fmt --check . || failed=1

# A file with many tests would hold up all others at the end, so each of its
# tests is a run of its own. A name that begins another one runs that as well.
for file in ./src/*.test.zhex; do
    names=$(sed -n 's/^word \(test-[a-z0-9-]*\)(.*/\1/p' "$file")
    if [ "$(echo "$names" | wc -l)" -gt 30 ]; then
        for name in $names; do echo "$file $name"; done
    else
        echo "$file"
    fi
done > "$logs/runs"
xargs -P "${JOBS:-$half}" -L 1 sh -c '
    log="$0/$(basename "$1").$2.log"
    if "$ZHEX" test "$1" ${2:+-k "$2"} > "$log" 2>&1; then
        echo "ok    $1${2:+ $2}: $(tail -n 1 "$log")"
    else
        echo "FAIL  $1${2:+ $2}"
        cat "$log"
        exit 1
    fi' "$logs" < "$logs/runs" || failed=1

(cd tools && "$ZHEX" test edit.test.zhex && "$ZHEX" test parts.test.zhex) > "$logs/tools.log" 2>&1 || { cat "$logs/tools.log"; failed=1; }

for module in ./src/*.zhex tools/*.zhex; do
    case $module in *.test.zhex) continue ;; esac
    grep -q '^ *## >' "$module" || continue
    "$ZHEX" doctests "$module" || { echo "FAIL  the examples in $module"; failed=1; }
done

# Every link from one page to another leads to a file, and the first page
# reaches every page. Every ticket command in the first page's table exists.
for page in README.md docs/*.md; do
    [ -f "$page" ] || continue
    links=$(grep -o '](\([^)]*\))' "$page" | sed 's/^](//; s/)$//')
    for link in $links; do
        case $link in
            http://*|https://*|mailto:*|'#'*) continue ;;
        esac
        target=${link%%#*}
        case $target in
            /*) path=$target ;;
            *) path=$(dirname "$page")/$target ;;
        esac
        if [ ! -e "$path" ]; then
            echo "broken link in $page: $link"
            failed=1
        fi
    done
done
for page in docs/*.md; do
    if ! grep -q "]($page)" README.md; then
        echo "README.md does not link to $page"
        failed=1
    fi
done
help=$("$ZHEX" run src/ticket.zhex help 2>/dev/null) || { echo "FAIL  ticket help"; failed=1; }
commands=$(grep '^|' README.md | grep -o '`ticket[^`]*`' | tr -d '`')
if [ -z "$commands" ]; then
    echo "README.md has no ticket command table"
    failed=1
fi
for command in $commands; do
    action=${command#ticket}
    action=${action# }
    if [ -z "$action" ]; then
        printf '%s\n' "$help" | grep -q '^usage: ticket' || { echo "missing command in ticket help: $command"; failed=1; }
    else
        printf '%s\n' "$help" | grep -q "ticket.*$action" || { echo "missing command in ticket help: $command"; failed=1; }
    fi
done

echo "$(cat "$logs"/*.log | grep '^PASS' | sort -u | wc -l) tests passed in $(ls ./src/*.test.zhex | wc -l) files"
exit $failed
