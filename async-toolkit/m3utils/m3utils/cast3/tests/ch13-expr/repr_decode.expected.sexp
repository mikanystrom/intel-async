(cast3-file
  (interface "ReprDecode"
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-def "srep" (represents-type (ident "state") (encoding-named "ord")))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReprDecode" (exports "ReprDecode")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "s" (ident "state")) (var-decl "r" (ident "srep")) (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "s") (val (bit-and (ident "x") (int-lit 3)) (ident "state"))) (assign (ident "r") (rep (ident "s") (ident "srep"))) (send (ident "R") (call "ord" (ident "s")))))))))))
