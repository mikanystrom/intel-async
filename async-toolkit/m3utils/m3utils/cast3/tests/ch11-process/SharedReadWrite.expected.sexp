(cast3-file
  (interface "SharedReadWrite"
    (type-opaque "T" (process-type
        (strap-port "counter" +- (nat-unbounded))
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "SharedReadWrite" (exports "SharedReadWrite")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (assign (ident "counter") (add (ident "counter") (int-lit 1))))))))))))
