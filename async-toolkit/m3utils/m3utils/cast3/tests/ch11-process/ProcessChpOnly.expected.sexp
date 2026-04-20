(cast3-file
  (interface "ProcessChpOnly"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessChpOnly" (exports "ProcessChpOnly")
    (reveal (ident "T") (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
