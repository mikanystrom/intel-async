(cast3-file
  (interface "E09Bitsize"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "E09Bitsize" (exports "E09Bitsize")
    (reveal "T" (process
      (chp
        (send (ident "R") (bitsize (nat-sugar-type (int-lit 8)))))))))
