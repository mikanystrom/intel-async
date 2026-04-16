(cast3-file
  (interface "B15Pragma"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "M" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B15Pragma" (exports "B15Pragma")
    (reveal "T" (process
      (chp
        (seq (pragma "schedule_together" ((ident "L") (ident "M"))) (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (par (recv (ident "L") (ident "x")) (recv (ident "M") (ident "y"))) (send (ident "R") (add (ident "x") (ident "y")))))))))
