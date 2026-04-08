(cast3-file
  (interface "BitOps"
    (type-opaque "T"
      (process-type
        (port "L" - (bits-type (int-lit 32)))
        (port "R" + (bits-type (int-lit 32))))))
  (module "BitOps" (exports "BitOps")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "x" (bits-type (int-lit 32)))
            (recv (ident "L") (ident "x"))
            (var-decl "hi" (bits-type (int-lit 16)))
            (assign (ident "hi") (bit-range (ident "x") (int-lit 31) (int-lit 16)))
            (var-decl "lo" (bits-type (int-lit 16)))
            (assign (ident "lo") (bit-range (ident "x") (int-lit 15) (int-lit 0)))
            (var-decl "swapped" (bits-type (int-lit 32)))
            (assign (ident "swapped")
              (or (lshift (ident "lo") (int-lit 16)) (ident "hi")))
            (send (ident "R")
              (xor (ident "swapped") (hex-lit 3735928559))))))))))
