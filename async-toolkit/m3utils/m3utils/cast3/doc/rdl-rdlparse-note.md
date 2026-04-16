# Technical note: rdl/rdlparse build failure

**Status:** unresolved, deferred to user.

**Symptom:** When running `make` from the m3utils top level, the `rdl/rdlparse`
package fails with:
```
Fatal Error: unable to open file for reading: ../ARM64_DARWIN/RdlPropertyComponent.i3: errno=2
```

This is a pre-existing failure unrelated to the cast3c work. All CSP-related
packages (simpletoken, cspgrammar, cspsimlib, mdd, cspc, cast3c, cspclib)
build cleanly.

**Likely cause:** A generated `.i3` file (`RdlPropertyComponent.i3`) is expected
in the build directory but is not produced. This suggests either:
- A missing `kyacc` or other generator step in the rdlparse build sequence
- A grammar definition file that no longer produces this output
- A stale `m3makefile` referencing files that no longer exist

**Reproduction:**
```sh
cd /Users/cast3dev/repo/async-toolkit/m3utils/m3utils
env PATH="/Users/mika/cm3/install/bin:$PATH" \
    RTA_CM3_HOME=/Users/mika/cm3/install \
    CM3=yes make 2>&1 | grep -A5 'rdl/rdlparse'
```

**To investigate:** check `rdl/rdlparse/src/m3makefile` and any associated
`.y`/`.l` grammar files. Compare against a working parser package like
`csp/cspparse/src/`.

**Impact:** Causes 1 failure in the `make` build. Does not block any cast3c
or CSP work. Listed in the cast3c gap report only because `make` is not
fully clean.
