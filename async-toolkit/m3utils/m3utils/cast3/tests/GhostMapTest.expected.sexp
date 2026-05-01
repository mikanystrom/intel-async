(cast3-file
  (interface "GhostMapTest"
    (type-opaque "T" (process-type
        (port "Addr" - (integer #f #f 8 (0 255)))
        (port "Data" - (integer #f #f 32 ()))
        (port "Out" + (integer #f #f 32 ()))))
    (ghost-var "mem" (map-type (integer #f #f 8 (0 255)) (integer #f #f 32 ()))))
  (module "GhostMapTest" (exports "GhostMapTest")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "addr" (integer #f #f 8 (0 255))) (var-decl "data" (integer #f #f 32 ())) (sequence (ghost-var-decl "m" (map-type (integer #f #f 8 (0 255)) (integer #f #f 32 ()))) (chp-block (do
          (sequence (recv (id Addr) (id addr)) (recv (id Data) (id data)) (ghost-assign (id m) (apply (id map_put) (id m) (id addr) (id data))) (send (id Out) (apply (id map_get) (id m) (id addr))))))))))))))
