(cast3-file
  (interface "PrecLandBitor"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PrecLandBitor" (exports "PrecLandBitor")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "b2i" (&& (eq (ident "x") (int-lit 1)) (eq (bit-or (ident "x") (int-lit 2)) (int-lit 3)))))))))))))
