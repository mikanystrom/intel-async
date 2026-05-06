#!/bin/bash
#
# verify-packages.sh — clean rebuild of base infrastructure + build/test packages
#
# Rebuilds the shared infrastructure (cspgrammar, cspsimlib, mdd,
# cspclib, cspc, cast3fe, cast3c, cast3 templates) ONCE, then
# builds and tests each named package.
#
# Usage:
#   cd $M3UTILS
#   bash cast3/scripts/verify-packages.sh minimips
#   bash cast3/scripts/verify-packages.sh minimips fp-add-sim
#   bash cast3/scripts/verify-packages.sh --no-clean minimips
#   bash cast3/scripts/verify-packages.sh --interpreted minimips
#
# Exits 0 if ALL packages pass, 1 if any fail.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
CM3="${CM3_BIN:-$(which cm3 2>/dev/null || echo cm3)}"
export PATH="$(dirname "$CM3"):${PATH}"
M3UTILS="$ROOT"
CAST3="$ROOT/cast3"
CSP="$ROOT/csp"
TARGET="${TARGET:-ARM64_DARWIN}"

# Options
CAST3_INTERPRETED=""
while [ $# -gt 0 ]; do
    case "$1" in
        --cast3-interpreted) CAST3_INTERPRETED=1; shift ;;
        *)                   break ;;
    esac
done

PACKAGES="$@"
if [ -z "$PACKAGES" ]; then
    echo "Usage: verify-packages.sh [--cast3-interpreted] PACKAGE..."
    echo ""
    echo "Known packages:"
    echo "  minimips     — MIPS sequential simulator (expected: 42)"
    echo "  fp-add-sim   — FP single-precision adder (expected: 1077936128)"
    exit 1
fi

echo "=== verify-packages.sh ==="
echo "ROOT:     $ROOT"
echo "CM3:      $CM3"
echo "TARGET:   $TARGET"
echo "PACKAGES: $PACKAGES"
echo ""

# Check prerequisites
if ! command -v cm3 >/dev/null 2>&1; then
    echo "FAIL: cm3 not found"
    exit 1
fi

# ================================================================
# Phase 1: Rebuild shared infrastructure (once)
# ================================================================

echo "--- Phase 1: Cleaning build artifacts ---"
find "$CSP" "$CAST3" -type d -name "$TARGET" -print -exec rm -rf {} + 2>/dev/null || true
echo ""

for pkg in \
    "$CSP/cspgrammar"  \
    "$CSP/cspsimlib"   \
    "$CSP/mdd"         \
    "$CSP/cspclib"     \
    "$CSP"             \
    "$CAST3/parse"     \
    "$CAST3/cast3runtime" \
    "$CAST3/interp"    \
    "$CAST3/cast3c"    \
    "$CAST3"           \
; do
    name=$(basename "$pkg")
    echo "--- Building $name ---"
    (cd "$pkg/src" && cm3 -override) || {
        echo "FAIL: $name build failed"
        exit 1
    }
done
echo ""
echo "--- Infrastructure build complete ---"
echo ""

# ================================================================
# Phase 2: Build and test each package
# ================================================================

# Package definitions: directory, setup command, expected output
package_dir() {
    case "$1" in
        minimips)    echo "$CAST3/designs/minimips" ;;
        fp-add-sim)  echo "$CAST3/designs/fp/fp-add-sim" ;;
        *)           echo "$CAST3/designs/$1" ;;
    esac
}

package_setup() {
    case "$1" in
        minimips)
            cp "$CSP/mips/tests/trivial.hex" \
               "$CAST3/designs/minimips/program.hex" ;;
        *)  ;;
    esac
}

package_expected() {
    case "$1" in
        minimips)    echo "42" ;;
        fp-add-sim)  echo "1077936128" ;;
        *)           echo "" ;;
    esac
}

FAIL_COUNT=0
PASS_COUNT=0

for pkg in $PACKAGES; do
    dir=$(package_dir "$pkg")
    expected=$(package_expected "$pkg")

    echo "=== Package: $pkg ==="

    if [ ! -d "$dir/src" ]; then
        echo "FAIL: directory $dir/src not found"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        continue
    fi

    # Setup (copy hex files etc.)
    package_setup "$pkg"

    if [ -n "$CAST3_INTERPRETED" ]; then
        # Interpreted mode: run through cast3interp
        INTERP="$CAST3/interp/$TARGET/cast3interp"
        if [ ! -x "$INTERP" ]; then
            echo "FAIL: cast3interp not found at $INTERP"
            FAIL_COUNT=$((FAIL_COUNT + 1))
            continue
        fi
        echo "--- Running $pkg (interpreted) ---"
        # TODO: determine how cast3interp runs multi-process designs
        echo "FAIL: $pkg — interpreted mode not yet implemented for designs"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        continue
    fi

    # Compiled mode: cast3c -> M3 -> cm3
    echo "--- Building $pkg ---"
    (cd "$dir" && \
        env M3UTILS="$M3UTILS" \
            PATH="$CAST3/cast3c/$TARGET:$CAST3/parse/$TARGET:$(dirname "$CM3"):${PATH}" \
        cm3 -override) || {
        echo "FAIL: $pkg build failed"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        continue
    }

    # Run
    SIM="$dir/$TARGET/sim"
    if [ ! -x "$SIM" ]; then
        echo "FAIL: $pkg — sim binary not found at $SIM"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        continue
    fi

    echo "--- Running $pkg ---"
    OUTPUT=$(cd "$dir" && gtimeout 30 "$SIM" 2>&1) || {
        echo "FAIL: $pkg — sim timed out or crashed"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        continue
    }
    echo "Output: $OUTPUT"

    # Check expected output
    VALUE=$(echo "$OUTPUT" | sed 's/^[0-9]*: [a-zA-Z_]*: //')

    if [ -z "$expected" ]; then
        echo "PASS: $pkg (no expected value — ran without error)"
        PASS_COUNT=$((PASS_COUNT + 1))
    elif [ "$VALUE" = "$expected" ]; then
        echo "PASS: $pkg = $expected"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        echo "FAIL: $pkg — expected '$expected', got '$VALUE'"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
    echo ""
done

# ================================================================
# Summary
# ================================================================

echo "=== Results ==="
echo "  PASS: $PASS_COUNT"
echo "  FAIL: $FAIL_COUNT"

if [ $FAIL_COUNT -gt 0 ]; then
    exit 1
else
    exit 0
fi
