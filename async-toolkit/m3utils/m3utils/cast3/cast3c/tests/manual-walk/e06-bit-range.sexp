(cast3-file
  (interface "E06BitRange"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "E06BitRange" (exports "E06BitRange")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 32))) (assign (ident "x") (hex-lit 3735928559)) (send (ident "R") (bit-range (ident "x") (int-lit 7) (int-lit 0)))))))))
