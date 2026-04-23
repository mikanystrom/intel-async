(cast3-file
  (interface "Parent"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "Child"
    (import (ident "Parent"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (reveal-partial (ident "T") (field-access (ident "Parent") "T")))
  (module "Child" (exports "Child")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "y") (add (ident "x") (int-lit 1))) (assert (eq (ident "y") (add (ident "x") (int-lit 1))) (string-lit "increment correct")) (send (ident "R") (ident "y")))))))))))
