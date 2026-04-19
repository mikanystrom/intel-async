(cast3-file
  (interface "ProcessExactMatch"
    (type-opaque "Base" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessExactMatch" (exports "ProcessExactMatch")
    (reveal "Base" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
