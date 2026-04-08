(cast3-file
  (interface "Addr"
    (type-opaque "T" (nat-sugar-type (int-lit 64))))
  (module "Addr" (exports "Addr")
    (reveal "T"
      (branded-type
        (nat-type (int-lit 0) (sub (exp (int-lit 2) (int-lit 48)) (int-lit 1)))))))
