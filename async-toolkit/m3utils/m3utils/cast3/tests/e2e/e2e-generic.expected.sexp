(cast3-file
  (generic-interface "Buffer" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (ident "W")))
        (port "R" + (bits-type (ident "W"))))))
  (interface-inst "Buffer8" (instantiated-type (ident "Buffer") (actuals (int-lit 8)))
)
  (module "Buffer" (exports "Buffer")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (bits-type (ident "W"))) (seq (recv (ident "L") (ident "x")) (assert (ge (ident "x") (int-lit 0)) (string-lit "received value non-negative")) (send (ident "R") (ident "x")))))))))))
