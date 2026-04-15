(cast3-file
  (interface "FcspCounter"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "FcspCounter" (exports "FcspCounter")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (assign (ident "x") (int-lit 0)) (loop
          (seq (send (ident "R") (ident "x")) (assign (ident "x") (add (ident "x") (int-lit 1)))))))))))
