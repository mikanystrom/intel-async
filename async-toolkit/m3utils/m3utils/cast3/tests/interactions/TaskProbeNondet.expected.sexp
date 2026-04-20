(cast3-file
  (interface "TaskProbeNondet"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TaskProbeNondet" (exports "TaskProbeNondet")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (sel
                (guard (probe (ident "A"))
                  (seq (recv (ident "A") (ident "x")) (send (ident "R") (ident "x"))))
                (guard (probe (ident "B"))
                  (seq (recv (ident "B") (ident "x")) (send (ident "R") (ident "x")))))))))))))
