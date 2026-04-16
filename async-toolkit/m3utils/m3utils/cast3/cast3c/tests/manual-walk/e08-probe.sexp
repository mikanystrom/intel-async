(cast3-file
  (interface "E08Probe"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "E08Probe" (exports "E08Probe")
    (reveal "T" (process
      (chp
        (loop
          (sel
                (guard (probe (ident "L"))
                  (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
