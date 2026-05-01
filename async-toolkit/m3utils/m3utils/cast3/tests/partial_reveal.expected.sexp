(cast3-file
  (interface "Addr"
    (type-opaque "T" (integer #f #f 64 ())))
  (module "Addr" (exports "Addr")
    (reveal (id T) (integer #f #f 48 (0 281474976710655)))))
