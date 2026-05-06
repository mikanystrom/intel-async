#!/bin/bash
# verify-minimips.sh — verify MiniMIPS (wrapper for verify-packages.sh)
exec bash "$(dirname "$0")/verify-packages.sh" "$@" minimips
