(cast3-file
  (interface "ReprDecode"
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-def "srep" (represents-type (named-type "state") (encoding-named "ord")))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ReprDecode" (exports "ReprDecode")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (var-decl "r" (named-type "srep")) (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (assign (ident "s") (val (bit-and (ident "x") (int-lit 3)) (named-type "state"))) (assign (ident "r") (rep (ident "s") (named-type "srep"))) (send (ident "R") (ord (ident "s")))))))))))
