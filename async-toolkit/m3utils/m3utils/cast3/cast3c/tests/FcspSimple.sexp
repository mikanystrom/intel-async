(cast3-file
  (interface "FcspSimple"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 32))))))
  (module "FcspSimple" (exports "FcspSimple")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (recv (ident "L") (ident "x")) (print (ident "x")))))))))
