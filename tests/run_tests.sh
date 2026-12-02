#!/bin/sh
# Runs the interpreter on every program in tests/ and compares its output
# (standard output and errors) with tests/expected/<name>.out.
#
# Usage: tests/run_tests.sh [--update]
#   --update  regenerates the expected outputs instead of comparing them.

BIN=./minilang
DIR=tests
EXPECTED=$DIR/expected

if [ ! -x "$BIN" ]; then
    echo "Binary $BIN not found. Run 'make' first." >&2
    exit 1
fi

mkdir -p "$EXPECTED"
passed=0
failed=0

for input in "$DIR"/*.mini; do
    name=$(basename "$input" .mini)
    expected="$EXPECTED/$name.out"
    actual=$(mktemp)

    "$BIN" "$input" > "$actual" 2>&1

    if [ "$1" = "--update" ]; then
        cp "$actual" "$expected"
        echo "updated  $name"
    elif [ -f "$expected" ] && cmp -s "$actual" "$expected"; then
        echo "PASS     $name"
        passed=$((passed + 1))
    else
        echo "FAIL     $name"
        [ -f "$expected" ] && diff -u "$expected" "$actual" | head -n 20
        failed=$((failed + 1))
    fi
    rm -f "$actual"
done

# Reading from standard input must give the same result as reading the file.
if [ "$1" != "--update" ]; then
    if "$BIN" < "$DIR/assignment_example.mini" 2>&1 | cmp -s - "$EXPECTED/assignment_example.out"; then
        echo "PASS     stdin"
        passed=$((passed + 1))
    else
        echo "FAIL     stdin"
        failed=$((failed + 1))
    fi
fi

if [ "$1" != "--update" ]; then
    echo
    echo "$passed passed, $failed failed"
fi

[ "$failed" -eq 0 ]
