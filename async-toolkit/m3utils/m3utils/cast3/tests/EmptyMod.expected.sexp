(cast3-file
  (interface "EmptyMod"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EmptyMod" (exports "EmptyMod")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
