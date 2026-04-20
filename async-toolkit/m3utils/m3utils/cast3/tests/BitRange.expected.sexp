(cast3-file
  (interface "BitRange"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 32)))
        (port "Lo" + (bits-type (int-lit 8)))
        (port "Hi" + (bits-type (int-lit 8))))))
  (module "BitRange" (exports "BitRange")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 32))) (loop
          (seq (recv (ident "A") (ident "x")) (send (ident "Lo") (bit-range (ident "x") (int-lit 7) (int-lit 0))) (send (ident "Hi") (bit-range (ident "x") (int-lit 31) (int-lit 24))))))))))))
