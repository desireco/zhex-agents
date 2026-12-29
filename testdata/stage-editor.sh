# Zhex imports siblings. Give the test editor its own copy in the test folder.
set -eu
cp testdata/test-editor.zhex.in "$1/test-editor.zhex"
for file in src/*.zhex; do
    case "$file" in
        *.test.zhex) ;;
        *) cp "$file" "$1/" ;;
    esac
done
