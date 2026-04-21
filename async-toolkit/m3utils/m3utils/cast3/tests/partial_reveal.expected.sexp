(cast3-file
  (interface "Addr"
    (type-opaque "T" (nat-sugar-type (int-lit 64))))
  (module "Addr" (exports "Addr")
    (reveal (ident "T") (nat-type (int-lit 0) (int-lit 281474976710655)))))
