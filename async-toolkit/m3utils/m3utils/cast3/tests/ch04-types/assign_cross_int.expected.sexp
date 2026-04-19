(cast3-file
  (interface "AssignCrossInt"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignCrossInt" (exports "AssignCrossInt")
    (reveal "T" (process
      (chp
        (seq (var-decl "n" (nat-sugar-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (var-decl "s" (sbits-type (int-lit 8))) (assign (ident "n") (int-lit 42)) (assign (ident "b") (ident "n")) (assign (ident "s") (ident "b")) (send (ident "R") (ident "s"))))))))
