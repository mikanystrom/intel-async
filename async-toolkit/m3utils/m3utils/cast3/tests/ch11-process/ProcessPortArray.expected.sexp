(cast3-file
  (interface "ProcessPortArray"
    (type-opaque "T" (process-type
        (port "L" - (array-type (subrange-type (int-lit 0) (int-lit 3)) (port-type (nat-sugar-type (int-lit 8)))))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessPortArray" (exports "ProcessPortArray")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl-init "sum" (nat-sugar-type (int-lit 8)) (int-lit 0)) (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (elab-loop "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (seq (recv (array-access (ident "L") (ident "i")) (ident "x")) (assign (ident "sum") (add (ident "sum") (ident "x"))))) (send (ident "R") (ident "sum"))))))))))
