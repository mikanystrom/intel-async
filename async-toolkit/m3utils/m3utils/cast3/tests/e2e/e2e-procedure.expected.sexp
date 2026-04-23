(cast3-file
  (interface "ProcTest"
    (type-def "result" (record-type
        (field "lo" (nat-sugar-type (int-lit 8)))
        (field "hi" (nat-sugar-type (int-lit 8)))))
    (func-forward "split"
      (formals (formal "x" - (nat-sugar-type (int-lit 16))))
      (ident "result"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 16)))
        (port "Lo" + (nat-sugar-type (int-lit 8)))
        (port "Hi" + (nat-sugar-type (int-lit 8))))))
  (module "ProcTest" (exports "ProcTest")
    (func-def "split"
      (formals (formal "x" - (nat-sugar-type (int-lit 16))))
      (ident "result")
      (seq (assign (field-access (ident "split") "lo") (bit-and (ident "x") (int-lit 255))) (assign (field-access (ident "split") "hi") (bit-and (rshift (ident "x") (int-lit 8)) (int-lit 255)))))
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 16))) (var-decl "r" (ident "result")) (seq (recv (ident "L") (ident "x")) (assign (ident "r") (call "split" (ident "x"))) (assert (eq (field-access (ident "r") "lo") (bit-and (ident "x") (int-lit 255))) (string-lit "lo byte correct")) (assert (eq (field-access (ident "r") "hi") (bit-and (rshift (ident "x") (int-lit 8)) (int-lit 255))) (string-lit "hi byte correct")) (send (ident "Lo") (field-access (ident "r") "lo")) (send (ident "Hi") (field-access (ident "r") "hi")))))))))))
