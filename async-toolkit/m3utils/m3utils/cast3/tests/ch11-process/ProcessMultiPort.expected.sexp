(cast3-file
  (interface "ProcessMultiPort"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "X" + (nat-sugar-type (int-lit 8)))
        (port "Y" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessMultiPort" (exports "ProcessMultiPort")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (loop
          (seq (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (par (send (ident "X") (add (ident "a") (ident "b"))) (send (ident "Y") (mul (ident "a") (ident "b")))))))))))))
