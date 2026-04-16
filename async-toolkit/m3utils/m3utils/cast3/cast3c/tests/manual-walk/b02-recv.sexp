(cast3-file
  (interface "B02Recv"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "B02Recv" (exports "B02Recv")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x"))))))))
