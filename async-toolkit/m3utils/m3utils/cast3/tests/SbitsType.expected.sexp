(cast3-file
  (interface "SbitsType"
    (type-opaque "T" (process-type
        (port "A" - (sbits-type (int-lit 16)))
        (port "B" + (sbits-type (int-lit 16))))))
  (module "SbitsType" (exports "SbitsType")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (sbits-type (int-lit 16))) (loop
          (seq (recv (ident "A") (ident "x")) (assign (ident "x") (add (ident "x") (int-lit 1))) (assign (ident "x") (sub (ident "x") (int-lit 1))) (assign (ident "x") (mul (ident "x") (int-lit 2))) (assign (ident "x") (bit-not (ident "x"))) (send (ident "B") (ident "x")))))))))))
