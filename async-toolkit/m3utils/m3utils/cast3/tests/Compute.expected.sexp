(cast3-file
  (interface "Compute"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "S" + (nat-sugar-type (int-lit 8))))))
  (interface "Debug"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "S" + (nat-sugar-type (int-lit 8))))))
  (module "ComputeImpl" (exports (ident "Compute") (ident "Debug"))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (print (ident "a")) (print (ident "b")) (send (ident "S") (add (ident "a") (ident "b"))))))))))))
