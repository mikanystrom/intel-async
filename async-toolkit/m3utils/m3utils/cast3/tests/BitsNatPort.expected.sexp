(cast3-file
  (interface "BitsNatPort"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "BitsNatPort" (exports "BitsNatPort")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (recv (ident "A") (ident "x")) (assign (ident "y") (ident "x")) (send (ident "R") (ident "y"))))))))))
