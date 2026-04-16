(cast3-file
  (interface "F04IntRange"
    (type-opaque "T" (process-type
        (port "R" + (int-type (neg (int-lit 50)) (int-lit 50))))))
  (module "F04IntRange" (exports "F04IntRange")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (int-type (neg (int-lit 50)) (int-lit 50))) (assign (ident "x") (sub (int-lit 0) (int-lit 7))) (send (ident "R") (ident "x"))))))))
