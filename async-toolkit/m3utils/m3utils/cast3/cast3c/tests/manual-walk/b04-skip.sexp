(cast3-file
  (interface "B04Skip"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B04Skip" (exports "B04Skip")
    (reveal "T" (process
      (chp
        (seq (skip) (send (ident "R") (int-lit 0))))))))
