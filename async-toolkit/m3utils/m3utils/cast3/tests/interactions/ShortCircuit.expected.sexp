(cast3-file
  (interface "ShortCircuit"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (bool-type)))))
  (module "ShortCircuit" (exports "ShortCircuit")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (&& (gt (ident "x") (int-lit 0)) (lt (ident "x") (int-lit 100)))) (send (ident "R") (|| (eq (ident "x") (int-lit 0)) (eq (ident "x") (int-lit 255)))))))))))))
