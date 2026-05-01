(cast3-file
  (interface "SetMembership"
    (type-def "op" (enum-type "add" "sub" "mul" "halt"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (bool-type)))))
  (module "SetMembership" (exports "SetMembership")
    (const-def "arith_ops" (set-literal (ident "op") "op.add" "op.sub" "op.mul"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "code" (ident "op")) (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "code") (val (ident "x") (ident "op"))) (send (ident "R") (set-member (ident "code") (ident "arith_ops")))))))))))
