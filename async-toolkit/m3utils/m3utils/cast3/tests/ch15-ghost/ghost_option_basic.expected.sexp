(cast3-file
  (interface "GhostOptionTest"
    (type-opaque T (process-type)))
  (module "GhostOptionTest" (exports "GhostOptionTest")
    (reveal (id T) (process
      (chp
        (sequence (ghost-var-decl "maybe" (option-type (integer #f #f () ()))) skip))))))
