(cast3-file
  (interface "ConstInChp"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ConstInChp" (exports "ConstInChp")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (const-def "MASK" (int-lit 15)) (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (bit-and (ident "x") (ident "MASK")))))))))))
