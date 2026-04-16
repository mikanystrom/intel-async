(cast3-file
  (interface "T03SbitsW"
    (type-opaque "T" (process-type
        (port "L" - (sbits-type (int-lit 16))))))
  (module "T03SbitsW" (exports "T03SbitsW")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (sbits-type (int-lit 16))) (recv (ident "L") (ident "x"))))))))
