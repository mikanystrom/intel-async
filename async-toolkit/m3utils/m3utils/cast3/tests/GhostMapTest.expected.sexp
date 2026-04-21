(cast3-file
  (interface "GhostMapTest"
    (type-opaque "T" (process-type
        (port "Addr" - (nat-type (int-lit 0) (int-lit 255)))
        (port "Data" - (bits-type (int-lit 32)))
        (port "Out" + (bits-type (int-lit 32)))))
    (ghost-var "mem" (map-type (nat-type (int-lit 0) (int-lit 255)) (bits-type (int-lit 32)))))
  (module "GhostMapTest" (exports "GhostMapTest")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "addr" (nat-type (int-lit 0) (int-lit 255))) (var-decl "data" (bits-type (int-lit 32))) (seq (ghost-var-decl "m" (map-type (nat-type (int-lit 0) (int-lit 255)) (bits-type (int-lit 32)))) (chp-block (loop
          (seq (recv (ident "Addr") (ident "addr")) (recv (ident "Data") (ident "data")) (ghost-assign (ident "m") (call "map_put" (ident "m") (ident "addr") (ident "data"))) (send (ident "Out") (call "map_get" (ident "m") (ident "addr"))))))))))))))
