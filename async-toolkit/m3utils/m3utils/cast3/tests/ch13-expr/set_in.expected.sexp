(cast3-file
  (interface "SetIn"
    (type-def "opfield" (enum-type "ADD" "SUB" "MUL" "DIV"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SetIn" (exports "SetIn")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "op" (named-type "opfield")) (chp-block (seq (recv (ident "L") (ident "x")) (assign (ident "op") (val (bit-and (ident "x") (int-lit 3)) (named-type "opfield"))) (det-sel
                (guard (set-member (ident "op") (set-literal (named-type "opfield") "ADD" "SUB"))
                  (send (ident "R") (int-lit 1)))
                (else-guard
                  (send (ident "R") (int-lit 0))))))))))))
