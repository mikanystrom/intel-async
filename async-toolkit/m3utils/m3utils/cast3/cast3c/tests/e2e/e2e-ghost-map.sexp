(cast3-file
  (interface "E2eGhostMap"
    (type-opaque "T" (process-type)))
  (module "E2eGhostMap" (exports "E2eGhostMap")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "cache" (map-type (nat-unbounded) (nat-unbounded))) (print (string-lit "map declared"))))))))
