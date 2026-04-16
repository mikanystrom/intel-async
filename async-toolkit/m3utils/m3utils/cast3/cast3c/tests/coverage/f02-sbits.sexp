(cast3-file
  (interface "F02Sbits"
    (type-opaque "T" (process-type
        (port "R" + (sbits-type (int-lit 8))))))
  (module "F02Sbits" (exports "F02Sbits")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (sbits-type (int-lit 8))) (assign (ident "x") (sub (int-lit 0) (int-lit 5))) (send (ident "R") (ident "x"))))))))
