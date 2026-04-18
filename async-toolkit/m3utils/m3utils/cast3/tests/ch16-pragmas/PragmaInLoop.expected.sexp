(cast3-file
  (interface "PragmaInLoop"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "PragmaInLoop" (exports "PragmaInLoop")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (pragma "max_cycles" ((int-lit 1))) (send (ident "R") (ident "x")))))))))))
