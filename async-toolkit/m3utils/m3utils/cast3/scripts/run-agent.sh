#!/bin/bash
# run-agent.sh — wrapper to launch claude as cast3dev
# Sudoers rule: mika ALL=(cast3dev) NOPASSWD: /path/to/run-agent.sh
export HOME=/Users/cast3dev
cd /Users/cast3dev/repo/async-toolkit/m3utils/m3utils
exec /opt/homebrew/bin/claude --dangerously-skip-permissions
