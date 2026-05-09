(cast3-file
  (interface "GhostMapBasic"
    (type-opaque T (process-type
        (port Addr - (integer #f #f 4 (0 15)))
        (port Data - (integer #f #f 8 (0 255)))))
    (ghost-var mem (map-type (integer #f #f 4 (0 15)) (integer #f #f 8 (0 255)))))
  (module "GhostMapBasic" (exports "GhostMapBasic")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 4 (0 15)) none)) (var1 (decl1 (id d) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (parallel (recv (id Addr) (id a)) (recv (id Data) (id d))) (ghost-assign (id mem) (apply (id map_put) (id mem) (id a) (id d))))))))))))
