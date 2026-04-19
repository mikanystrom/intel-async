(cast3-file
  (interface "TypeOps"
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "TypeOps" (exports "TypeOps")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (chp-block (seq (assign (ident "s") (first (named-type "state"))) (assign (ident "s") (succ (ident "s"))) (send (ident "R") (add (ord (ident "s")) (bitsize (bits-type (int-lit 8)))))))))))))
