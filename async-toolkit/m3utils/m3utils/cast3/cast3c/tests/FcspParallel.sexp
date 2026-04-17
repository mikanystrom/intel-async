(cast3-file
  (interface "FcspParallel"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 32)))
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "FcspParallel" (exports "FcspParallel")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (var-decl "y" (nat-sugar-type (int-lit 32))) (recv (ident "L") (ident "x")) (assign (ident "y") (add (ident "x") (int-lit 1))) (send (ident "R") (ident "y")))))))))
