(cast3-file
  (interface "SharedArray"
    (type-opaque "T" (process-type
        (port "lookup" - (array-type (int-lit 0) (int-lit 15) (shared-type (bits-type (int-lit 8)))))
        (port "L" - (nat-type (int-lit 0) (int-lit 15)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SharedArray" (exports "SharedArray")
    (reveal (ident "T") (process
      (chp
        (seq (var-decl "idx" (nat-type (int-lit 0) (int-lit 15))) (chp-block (loop
          (seq (recv (ident "L") (ident "idx")) (send (ident "R") (array-access (ident "lookup") (ident "idx"))))))))))))
