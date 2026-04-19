(cast3-file
  (interface "AssignSimple"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignSimple" (exports "AssignSimple")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (assign (ident "x") (add (ident "x") (int-lit 1))) (send (ident "R") (ident "x"))))))))))
