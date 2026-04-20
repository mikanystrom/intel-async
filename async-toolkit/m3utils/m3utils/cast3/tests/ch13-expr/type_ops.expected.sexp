(cast3-file
  (interface "TypeOps"
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-def "byte" (bits-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "R" + (ident "byte")))))
  (module "TypeOps" (exports "TypeOps")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "s" (ident "state")) (seq (assign (ident "s") (first (ident "state"))) (assign (ident "s") (call "succ" (ident "s"))) (send (ident "R") (add (call "ord" (ident "s")) (bitsize (ident "byte"))))))))))))
