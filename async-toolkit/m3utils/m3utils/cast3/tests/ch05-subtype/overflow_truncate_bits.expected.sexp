(cast3-file
  (interface "OverflowTruncateBits"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "OverflowTruncateBits" (exports "OverflowTruncateBits")
    (reveal "T" (process
      (chp
        (seq (var-decl "b" (bits-type (int-lit 8))) (assign (ident "b") (add (int-lit 200) (int-lit 100))) (send (ident "R") (ident "b"))))))))
