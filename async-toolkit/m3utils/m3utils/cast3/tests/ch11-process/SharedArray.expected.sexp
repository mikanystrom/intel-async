(cast3-file
  (interface "SharedArray"
    (type-opaque "T" (process-type
        (port "lookup" - (array-type (subrange-type (int-lit 0) (int-lit 15)) (shared-type (bits-type (int-lit 8)))))
        (port "L" - (nat-type (int-lit 0) (int-lit 15)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SharedArray" (exports "SharedArray")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "idx" (nat-type (int-lit 0) (int-lit 15))) (loop
          (seq (recv (ident "L") (ident "idx")) (send (ident "R") (array-access (ident "lookup") (ident "idx"))))))))))))
