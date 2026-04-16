(cast3-file
  (interface "FcspBits"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "FcspBits" (exports "FcspBits")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 32))) (var-decl "y" (nat-sugar-type (int-lit 32))) (assign (ident "x") (int-lit 3236805310)) (assign (ident "y") (int-lit 12)) (send (ident "R") (bit-range (ident "x") (int-lit 23) (int-lit 12))) (print (bit-range (ident "x") (int-lit 23) (int-lit 12)))))))))
