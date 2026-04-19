(cast3-file
  (interface "E2eAccumulator"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 16))))))
  (module "E2eAccumulator" (exports "E2eAccumulator")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "sum" (bits-type (int-lit 16))) (chp-block (seq (assign (ident "sum") (int-lit 0)) (loop
          (seq (recv (ident "L") (ident "x")) (assign (ident "sum") (bit-and (add (ident "sum") (ident "x")) (int-lit 65535))) (send (ident "R") (ident "sum"))))))))))))
