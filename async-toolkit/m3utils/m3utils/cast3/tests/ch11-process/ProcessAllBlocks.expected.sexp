(cast3-file
  (interface "ProcessAllBlocks"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessAllBlocks" (exports "ProcessAllBlocks")
    (reveal (ident "T") (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))       (subcells
)       (prs "")       (env (named-env "test1"       (chp
        (seq (send (ident "L") (int-lit 42)) (recv-discard (ident "R"))))))))))
