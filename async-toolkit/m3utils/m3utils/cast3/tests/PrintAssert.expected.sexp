(cast3-file
  (interface "PrintAssert"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "PrintAssert" (exports "PrintAssert")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (print (ident "x")) (assert (ident "x")) (send (ident "R") (ident "x")))))))))))
