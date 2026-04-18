(cast3-file
  (interface "MultiBlockProcess"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "MultiBlockProcess" (exports "MultiBlockProcess")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (int-lit 1))))))))       (subcells
)       (env (named-env "basic_test"       (chp
        (seq (send (ident "L") (int-lit 10)) (var-decl "y" (nat-sugar-type (int-lit 8))) (chp-block (seq (recv (ident "R") (ident "y")) (assert (eq (ident "y") (int-lit 11)))))))))))))
