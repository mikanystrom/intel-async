(cast3-file
  (interface "OverflowTruncateBits"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "OverflowTruncateBits" (exports "OverflowTruncateBits")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "b" (bits-type (int-lit 8))) (seq (assign (ident "b") (add (int-lit 200) (int-lit 100))) (send (ident "R") (ident "b"))))))))))
