(cast3-file
  (interface "FcspSelect"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 32)))
        (port "M" - (nat-sugar-type (int-lit 32)))
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "FcspSelect" (exports "FcspSelect")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (simple-if
                (guard (probe (ident "L"))
                  (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))
                (guard (probe (ident "M"))
                  (seq (recv (ident "M") (ident "x")) (send (ident "R") (ident "x"))))))))))))
