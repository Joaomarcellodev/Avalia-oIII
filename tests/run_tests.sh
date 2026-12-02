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

# Checks the exit status of a command: check <name> <expected> <command...>
check_status() {
    name=$1
    expected=$2
    shift 2
    "$@" > /dev/null 2>&1
    status=$?
    if [ "$status" -eq "$expected" ]; then
        echo "PASS     $name"
        passed=$((passed + 1))
    else
        echo "FAIL     $name (exit status $status, expected $expected)"
        failed=$((failed + 1))
    fi
}

if [ "$1" != "--update" ]; then
    check_status "status: valid program"  0 "$BIN" "$DIR/assignment_example.mini"
    check_status "status: runtime errors" 1 "$BIN" "$DIR/runtime_errors.mini"
    check_status "status: syntax errors"  1 "$BIN" "$DIR/syntax_errors.mini"
    check_status "status: missing file"   1 "$BIN" "$DIR/does_not_exist.mini"
    check_status "status: help"           0 "$BIN" --help
    check_status "status: extra argument" 1 "$BIN" a b
fi

if [ "$1" != "--update" ]; then
    echo
    echo "$passed passed, $failed failed"
fi

[ "$failed" -eq 0 ]
