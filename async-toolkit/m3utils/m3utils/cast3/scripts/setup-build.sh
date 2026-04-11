#!/bin/sh
# setup-build.sh — Generate .top files for cm3 -override builds.
#
# The cm3 build system reads .top to find the project root via the
# m3overrides mechanism.  This file contains an absolute path and
# must not be checked into git.
#
# Usage:
#   cd cast3 && bash scripts/setup-build.sh
#
# Or from the m3utils root:
#   make .top   (the top-level Makefile already does this)

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
M3UTILS_ROOT="$(cd "$CAST3_ROOT/.." && pwd)"

# Generate .top at the m3utils root (if not already there)
if [ ! -f "$M3UTILS_ROOT/.top" ]; then
    echo "TOP=\"$M3UTILS_ROOT\"" > "$M3UTILS_ROOT/.top"
    echo "Created $M3UTILS_ROOT/.top"
else
    echo "$M3UTILS_ROOT/.top already exists"
fi

# Generate .top in the parser source directory (cm3 needs it there
# for standalone builds via cd cast3/parse/src && cm3 -override)
PARSE_SRC="$CAST3_ROOT/parse/src"
if [ -d "$PARSE_SRC" ]; then
    echo "TOP=\"$M3UTILS_ROOT\"" > "$PARSE_SRC/.top"
    echo "Created $PARSE_SRC/.top"
fi

echo "Build environment ready."
