(cast3-file
  (interface "F17Pragma"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "F17Pragma" (exports "F17Pragma")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (pragma "schedule_together" ((ident "L") (ident "R"))) (send (ident "R") (ident "x"))))))))))
