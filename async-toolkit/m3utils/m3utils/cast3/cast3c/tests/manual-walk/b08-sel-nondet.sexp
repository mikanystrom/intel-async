(cast3-file
  (interface "B08SelNondet"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B08SelNondet" (exports "B08SelNondet")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (sel
                (guard (probe (ident "A"))
                  (recv (ident "A") (ident "x")))
                (guard (probe (ident "B"))
                  (recv (ident "B") (ident "x")))) (send (ident "R") (ident "x"))))))))))
