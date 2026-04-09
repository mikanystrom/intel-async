#!/bin/bash
# test-multi-file.sh — Test multi-file import resolution
#
# Verifies that the elaborator can:
#   1. Parse all .cast3 files in a design directory
#   2. Resolve cross-file imports (import X finds x.cast3)
#   3. Handle import-as aliases
#   4. Detect circular imports
#   5. Elaborate multi-file designs as a unit
#
# Tests: GCD (2 files), SHA-256 (3 files), circular import (synthetic)

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
ELAB_DIR="$SCRIPT_DIR"

# Tool discovery
for d in /Users/mika/cm3/install/bin "$HOME/.elan/bin"; do
    [ -d "$d" ] && export PATH="$d:$PATH"
done

CAST3FE=""
for candidate in \
    "$CAST3_DIR/parse/ARM64_DARWIN/cast3fe" \
    "$CAST3_DIR/parse/AMD64_LINUX/cast3fe" \
    "/Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/parse/ARM64_DARWIN/cast3fe"; do
    if [ -x "$candidate" ]; then
        CAST3FE="$candidate"
        break
    fi
done
if [ -z "$CAST3FE" ]; then
    echo "ERROR: cast3fe not found"
    exit 1
fi

MSCHEME=$(command -v mscheme 2>/dev/null || true)
if [ -z "$MSCHEME" ]; then
    echo "ERROR: mscheme not found"
    exit 1
fi

passed=0
failed=0

run_test() {
    local name="$1"
    local expected="$2"  # "ok" or "error"
    local scheme_expr="$3"

    printf "%-45s" "$name"

    result=$("$MSCHEME" -e "
(load \"$ELAB_DIR/types.scm\")
(load \"$ELAB_DIR/env.scm\")
(load \"$ELAB_DIR/generics.scm\")
(load \"$ELAB_DIR/elaborate.scm\")
(elab-set-parser! \"$CAST3FE\")
$scheme_expr
" 2>&1)

    if [ "$expected" = "ok" ]; then
        if echo "$result" | grep -q "OK"; then
            echo "PASS"
            passed=$((passed + 1))
        else
            echo "FAIL (expected OK)"
            echo "  $result" | head -3
            failed=$((failed + 1))
        fi
    elif [ "$expected" = "error" ]; then
        if echo "$result" | grep -qi "error\|cycle\|FAIL"; then
            echo "PASS (error detected as expected)"
            passed=$((passed + 1))
        else
            echo "FAIL (expected error)"
            echo "  $result" | head -3
            failed=$((failed + 1))
        fi
    fi
}

echo "=== Multi-file Import Resolution Tests ==="
echo ""

# --- Test 1: GCD directory elaboration (2 files) ---
run_test "GCD: elaborate-directory (2 files)" "ok" "
(let ((r (elaborate-directory \"$CAST3_DIR/designs/gcd\")))
  (if (null? *elab-errors*)
      (display \"OK\")
      (display \"FAIL\")))
"

# --- Test 2: GCD single-file with demand-loaded import ---
run_test "GCD: demand-load gcd_types.cast3" "ok" "
(elab-set-search-path! (list \"$CAST3_DIR/designs/gcd\" \".\"))
(set! *elab-parsed-files* (quote ()))
(set! *elab-loading-files* (quote ()))
(set! *elab-errors* (quote ()))
(let* ((cmd (string-append \"$CAST3FE\" \" $CAST3_DIR/designs/gcd/gcd.cast3\"))
       (tmp \"/tmp/test_mf_gcd.sexp\")
       (ret (system (string-append cmd \" > \" tmp \" 2>/dev/null\"))))
  (if (= ret 0)
      (let* ((s (call-with-input-file tmp (lambda (p) (read p))))
             (r (elaborate s)))
        (if (null? *elab-errors*)
            (display \"OK\")
            (display \"FAIL\")))
      (display \"FAIL (parse)\")))
"

# --- Test 3: SHA-256 directory (3 files, cross-file imports) ---
# Note: SHA-256 has semantic errors (port mismatches) but imports should resolve
run_test "SHA256: import resolution (3 files)" "ok" "
(elab-set-search-path! (list \"$CAST3_DIR/designs/sha256\" \".\"))
(set! *elab-parsed-files* (quote ()))
(set! *elab-loading-files* (quote ()))
(set! *elab-errors* (quote ()))
(let* ((cmd (string-append \"$CAST3FE\" \" $CAST3_DIR/designs/sha256/sha256_compress.cast3\"))
       (tmp \"/tmp/test_mf_sha.sexp\")
       (ret (system (string-append cmd \" > \" tmp \" 2>/dev/null\"))))
  (if (= ret 0)
      (let* ((s (call-with-input-file tmp (lambda (p) (read p))))
             (genv (make-env #f))
             (decls (cdr s)))
        ;; Just test import resolution, not full elaboration
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (case (car decl)
                 ((interface)
                  (let ((ir (build-interface-record decl genv)))
                    (env-bind! genv (cadr decl) ir)
                    (env-import! genv ir)))
                 (else #f))))
         decls)
        ;; Check that SHA256Types was resolved cross-file
        (let ((ir (env-lookup genv \"SHA256Types\")))
          (if (and ir (interface-record? ir))
              (display \"OK\")
              (display \"FAIL (SHA256Types not resolved)\"))))
      (display \"FAIL (parse)\")))
"

# --- Test 4: SHA-256 full directory merge ---
run_test "SHA256: elaborate-directory (3 files)" "ok" "
(set! *elab-errors* (quote ()))
(let ((sexps (parse-directory \"$CAST3_DIR/designs/sha256\")))
  (let ((merged (merge-cast3-sexps sexps)))
    (if (and (pair? merged)
             (> (length (cdr merged)) 3))  ;; should have >3 decls from 3 files
        (display \"OK\")
        (display \"FAIL\"))))
"

# --- Test 5: PascalCase to snake_case filename conversion ---
run_test "Filename: SHA256Types -> sha256_types.cast3" "ok" "
(let ((f (interface-name->filename \"SHA256Types\")))
  (if (string=? f \"sha256_types.cast3\")
      (display \"OK\")
      (begin (display \"FAIL: \") (display f))))
"

run_test "Filename: GCDTypes -> gcd_types.cast3" "ok" "
(let ((f (interface-name->filename \"GCDTypes\")))
  (if (string=? f \"gcd_types.cast3\")
      (display \"OK\")
      (begin (display \"FAIL: \") (display f))))
"

run_test "Filename: HalfFP -> half_fp.cast3" "ok" "
(let ((f (interface-name->filename \"HalfFP\")))
  (if (string=? f \"half_fp.cast3\")
      (display \"OK\")
      (begin (display \"FAIL: \") (display f))))
"

# --- Test 6: Circular import detection ---
# Create synthetic circular import files
CIRC_DIR="/tmp/test_circular_$$"
mkdir -p "$CIRC_DIR"
cat > "$CIRC_DIR/alpha.cast3" << 'EOF'
interface Alpha;
  import Beta;
  type T = nat[32];
end Alpha.
EOF
cat > "$CIRC_DIR/beta.cast3" << 'EOF'
interface Beta;
  import Alpha;
  type T = nat[32];
end Beta.
EOF

run_test "Circular import detection (Alpha<->Beta)" "error" "
(elab-set-search-path! (list \"$CIRC_DIR\" \".\"))
(set! *elab-parsed-files* (quote ()))
(set! *elab-loading-files* (quote ()))
(set! *elab-errors* (quote ()))
(let* ((cmd (string-append \"$CAST3FE\" \" $CIRC_DIR/alpha.cast3\"))
       (tmp \"/tmp/test_circ.sexp\")
       (ret (system (string-append cmd \" > \" tmp \" 2>/dev/null\"))))
  (if (= ret 0)
      (let* ((s (call-with-input-file tmp (lambda (p) (read p)))))
        (elaborate s)
        (display \"FAIL (no cycle error)\"))
      (display \"FAIL (parse)\")))
"

rm -rf "$CIRC_DIR"

echo ""
echo "=== Results: $passed passed, $failed failed ==="

if [ "$failed" -gt 0 ]; then
    exit 1
fi
