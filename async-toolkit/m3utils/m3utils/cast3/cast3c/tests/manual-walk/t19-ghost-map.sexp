(cast3-file
  (interface "T19GhostMap"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "T19GhostMap" (exports "T19GhostMap")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "m" (map-type (nat-type (int-lit 0) (int-lit 15)) (nat-sugar-type (int-lit 8)))) (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x"))))))))
