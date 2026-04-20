(cast3-file
  (interface "GhostMap"
    (type-opaque "T" (process-type
        (port "Addr" - (nat-type (int-lit 0) (int-lit 15)))
        (port "Data" - (nat-sugar-type (int-lit 8)))))
    (ghost-var "mem" (map-type (nat-type (int-lit 0) (int-lit 15)) (nat-sugar-type (int-lit 8)))))
  (module "GhostMap" (exports "GhostMap")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (nat-type (int-lit 0) (int-lit 15))) (var-decl "d" (nat-sugar-type (int-lit 8))) (loop
          (seq (par (recv (ident "Addr") (ident "a")) (recv (ident "Data") (ident "d"))) (ghost-assign (ident "mem") (call "map_put" (ident "mem") (ident "a") (ident "d"))))))))))))
