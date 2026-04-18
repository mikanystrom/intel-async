(cast3-file
  (interface "SimpleIf"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "SimpleIf" (exports "SimpleIf")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl-init "y" (nat-sugar-type (int-lit 8)) (int-lit 0)) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (simple-if
                (guard (gt (ident "x") (int-lit 100))
                  (assign (ident "y") (ident "x")))) (send (ident "R") (ident "y")))))))))))
