(cast3-file
  (interface "GhostSeqTest"
    (type-opaque T (process-type)))
  (module "GhostSeqTest" (exports "GhostSeqTest")
    (reveal (id T) (process
      (chp
        (sequence (ghost-var-decl "trace" (seq-type (integer #f #f () ()))) skip))))))
