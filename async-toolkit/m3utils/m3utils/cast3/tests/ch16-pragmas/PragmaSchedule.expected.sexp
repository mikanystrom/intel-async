(cast3-file
  (interface "PragmaSchedule"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "M" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "PragmaSchedule" (exports "PragmaSchedule")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (loop
          (seq (par (recv (ident "L") (ident "a")) (recv (ident "M") (ident "b"))) (pragma "schedule_together" ((ident "L") (ident "M"))) (send (ident "R") (add (ident "a") (ident "b"))))))))))))
