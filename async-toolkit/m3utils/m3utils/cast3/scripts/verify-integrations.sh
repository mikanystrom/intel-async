#!/bin/bash
# verify-integrations.sh — run all integration tests
exec bash "$(dirname "$0")/verify-packages.sh" "$@" minimips fp-add-sim
