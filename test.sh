#!/bin/sh
# Everything a change has to pass: the format, every test file and the examples
# in the comments. JOBS test files run at a time, 4 by default. ZHEX names the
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
failed=0

"$ZHEX" fmt --check . || failed=1

ls ./*.test.zhex | xargs -P "${JOBS:-4}" -I{} sh -c '
    if "$ZHEX" test "$1" > "$2/$1.log" 2>&1; then
        echo "ok    $1: $(tail -n 1 "$2/$1.log")"
    else
        echo "FAIL  $1"
        cat "$2/$1.log"
        exit 1
    fi' sh {} "$logs" || failed=1

for module in ./*.zhex; do
    case $module in *.test.zhex) continue ;; esac
    grep -q '^ *## >' "$module" || continue
    "$ZHEX" doctests "$module" || { echo "FAIL  the examples in $module"; failed=1; }
done

echo "$(cat "$logs"/*.log | grep -c '^PASS') tests passed in $(ls ./*.test.zhex | wc -l) files"
exit $failed
