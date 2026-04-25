# cast3c Known Issues and Workarounds

## Hardcoded cm3 Install Paths

**Files:** Most scripts in `tests/` and `scripts/`

Scripts use `PATH="/Users/mika/cm3/install/bin:$PATH"` and similar
fallback paths. These are harmless — they add to PATH and are
skipped if the directory doesn't exist. The mscheme and cm3 binary
locations are tried in order with `command -v` first.

## cm3 Build Flakiness

Concurrent cm3 invocations sharing the same ARM64_DARWIN build
cache can produce "unable to open file" or "imported interface
contains errors" failures. This affects the acceptance test suite
(run-acceptance.sh) which compiles 50 tests sequentially — each
test does a full `rm -rf build` to avoid stale state.

Workaround: re-run failing tests individually. The build
infrastructure is correct; the failures are from file system
race conditions in cm3's parallel C backend.
