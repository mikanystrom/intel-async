(cast3-file
  (interface "DeepNesting"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "X" + (nat-sugar-type (int-lit 8)))
        (port "Y" + (nat-sugar-type (int-lit 8))))))
  (module "DeepNesting" (exports "DeepNesting")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (par (loop
          (det-sel
                (guard (probe (ident "A"))
                  (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (seq (recv (ident "A") (ident "a")) (send (ident "X") (ident "a"))))))
                (guard (probe (ident "B"))
                  (chp-block (seq (var-decl "b" (nat-sugar-type (int-lit 8))) (seq (recv (ident "B") (ident "b")) (send (ident "Y") (ident "b")))))))) (loop
          (sel
                (guard (probe (ident "A"))
                  (chp-block (seq (var-decl "a2" (nat-sugar-type (int-lit 8))) (seq (recv (ident "A") (ident "a2")) (send (ident "Y") (ident "a2")))))))))))))))
