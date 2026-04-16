(cast3-file
  (interface "T02BitsW"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 16))))))
  (module "T02BitsW" (exports "T02BitsW")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 16))) (recv (ident "L") (ident "x"))))))))
