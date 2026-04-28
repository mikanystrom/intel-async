(cast3-file
  (interface "GhostSeqTest"
    (type-opaque "T" (process-type)))
  (module "GhostSeqTest" (exports "GhostSeqTest")
    (reveal (ident "T") (process
      (chp
        (seq (ghost-var-decl "trace" (seq-type (nat-unbounded))) (chp-block (skip))))))))
