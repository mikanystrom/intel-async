(cast3-file
  (interface "F10BitRange"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 4))))))
  (module "F10BitRange" (exports "F10BitRange")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 16))) (var-decl "y" (bits-type (int-lit 4))) (assign (ident "x") (int-lit 43981)) (assign (ident "y") (bit-range (ident "x") (int-lit 7) (int-lit 4))) (send (ident "R") (ident "y"))))))))
