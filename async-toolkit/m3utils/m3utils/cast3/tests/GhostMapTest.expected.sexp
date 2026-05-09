(cast3-file
  (interface "GhostMapTest"
    (type-opaque T (process-type
        (port Addr - (integer #f #f 8 (0 255)))
        (port Data - (integer #f #f 32 ()))
        (port Out + (integer #f #f 32 ()))))
    (ghost-var mem (map-type (integer #f #f 8 (0 255)) (integer #f #f 32 ()))))
  (module "GhostMapTest" (exports "GhostMapTest")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id addr) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id data) (integer #f #f 32 ()) none)) (sequence (ghost-var-decl "m" (map-type (integer #f #f 8 (0 255)) (integer #f #f 32 ()))) (do
          (#t (sequence (recv (id Addr) (id addr)) (recv (id Data) (id data)) (ghost-assign (id m) (apply (id map_put) (id m) (id addr) (id data))) (send (id Out) (apply (id map_get) (id m) (id addr)))))))))))))
