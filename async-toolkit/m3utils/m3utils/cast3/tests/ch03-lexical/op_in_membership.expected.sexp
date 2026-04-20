(cast3-file
  (interface "OpInMembership"
    (type-def "op" (enum-type "add" "sub" "mul"))
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpInMembership" (exports "OpInMembership")
    (const-def "arith" (set-literal (ident "op") "add" "sub"))
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "o" (ident "op")) (seq (assign (ident "o") (ident "add")) (send (ident "R") (set-member (ident "o") (ident "arith")))))))))))
