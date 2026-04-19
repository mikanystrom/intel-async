(cast3-file
  (interface "BitsNat"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "BitsNat" (exports "BitsNat")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (bits-type (int-lit 8))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))
