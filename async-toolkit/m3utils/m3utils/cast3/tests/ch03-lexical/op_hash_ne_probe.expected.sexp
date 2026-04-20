(cast3-file
  (interface "OpHashNeProbe"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (bool-type)))))
  (module "OpHashNeProbe" (exports "OpHashNeProbe")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (det-sel
                (guard (probe (ident "L"))
                  (seq (recv (ident "L") (ident "x")) (send (ident "R") (ne (ident "x") (int-lit 0))))))))))))))
