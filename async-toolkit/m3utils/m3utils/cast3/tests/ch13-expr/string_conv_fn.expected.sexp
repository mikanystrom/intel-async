(cast3-file
  (interface "StringConvFn"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "StringConvFn" (exports "StringConvFn")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (print (string-conv (ident "x") (int-lit 16))) (send (ident "R") (ident "x"))))))))))
