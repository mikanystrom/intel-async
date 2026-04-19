(cast3-file
  (interface "OpInMembership"
    (type-def "op" (enum-type "add" "sub" "mul"))
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpInMembership" (exports "OpInMembership")
    (const-def "arith" (set-literal (named-type "op") "add" "sub"))
    (reveal "T" (process
      (chp
        (seq (var-decl "o" (named-type "op")) (assign (ident "o") (ident "add")) (send (ident "R") (set-member (ident "o") (ident "arith")))))))))
