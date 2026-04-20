(cast3-file
  (interface "ProcessRevealSubtype"
    (type-opaque "Base" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessRevealSubtype" (exports "ProcessRevealSubtype")
<<<<<<< HEAD
    (reveal "(ident "Base")" (process
=======
    (reveal (ident "Base") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (int-lit 1))))))))))))
