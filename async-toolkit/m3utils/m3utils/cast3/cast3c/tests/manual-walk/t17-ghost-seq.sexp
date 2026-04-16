(cast3-file
  (interface "T17GhostSeq"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "T17GhostSeq" (exports "T17GhostSeq")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "trace" (seq-type (nat-unbounded))) (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x"))))))))
