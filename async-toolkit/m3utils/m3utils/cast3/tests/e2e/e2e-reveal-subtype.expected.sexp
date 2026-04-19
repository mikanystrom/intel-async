(cast3-file
  (interface "Parent"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "Child"
    (import "Parent")
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (reveal-partial "T" (qualified-type "Parent" "T")))
  (module "Child" (exports "Child")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (var-decl "y" (nat-sugar-type (int-lit 8))) (assign (ident "y") (add (ident "x") (int-lit 1))) (assert (eq (ident "y") (add (ident "x") (int-lit 1))) (string-lit "increment correct")) (send (ident "R") (ident "y")))))))))
