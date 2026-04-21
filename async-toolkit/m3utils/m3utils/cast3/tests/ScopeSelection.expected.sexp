(cast3-file
  (interface "ScopeSelection"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ScopeSelection" (exports "ScopeSelection")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (sel
                (guard (gt (ident "x") (int-lit 100))
                  (chp-block (seq (var-decl "big" (nat-sugar-type (int-lit 8))) (seq (assign (ident "big") (ident "x")) (send (ident "R") (ident "big"))))))
                (guard (le (ident "x") (int-lit 100))
                  (chp-block (seq (var-decl "small" (nat-sugar-type (int-lit 8))) (seq (assign (ident "small") (add (ident "x") (int-lit 1))) (send (ident "R") (ident "small"))))))))))))))))
