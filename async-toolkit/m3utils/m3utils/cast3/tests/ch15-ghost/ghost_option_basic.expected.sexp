(cast3-file
  (interface "GhostOptionTest"
    (type-opaque "T" (process-type)))
  (module "GhostOptionTest" (exports "GhostOptionTest")
    (reveal (ident "T") (process
      (chp
        (seq (ghost-var-decl "maybe" (option-type (nat-unbounded))) (chp-block (skip))))))))
