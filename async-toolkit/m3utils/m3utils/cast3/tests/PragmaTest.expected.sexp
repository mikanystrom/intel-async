(cast3-file
  (interface "PragmaTest"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "M" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PragmaTest" (exports "PragmaTest")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "y" (bits-type (int-lit 8))) (var-decl "tmp" (bits-type (int-lit 8))) (loop
          (seq (pragma "schedule_together" ((ident "L") (ident "M"))) (par (recv (ident "L") (ident "x")) (recv (ident "M") (ident "y"))) (pragma "max_cycles" ((int-lit 2))) (assign (ident "tmp") (ident "x")) (assign (ident "tmp") (add (ident "tmp") (ident "y"))) (send (ident "R") (ident "tmp")))))))))))
