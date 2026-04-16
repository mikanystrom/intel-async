(cast3-file
  (interface "T18GhostSet"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "T18GhostSet" (exports "T18GhostSet")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "seen" (set-type (nat-type (int-lit 0) (int-lit 31)))) (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x"))))))))
