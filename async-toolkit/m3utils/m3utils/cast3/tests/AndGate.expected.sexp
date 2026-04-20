(cast3-file
  (interface "AndGate"
    (type-opaque "T" (process-type
        (port "A" - (bool-type))
        (port "B" - (bool-type))
        (port "Y" + (bool-type)))))
  (module "AndGateBeh" (exports (ident "AndGate"))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (loop
          (seq (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (send (ident "Y") (bit-and (ident "a") (ident "b")))))))))))
  (module "AndGatePRS" (exports (ident "AndGate"))
    (reveal "(ident "T")" (process
      (prs "A & B -> Y+
~A | ~B -> Y-")))))
=======
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (seq (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (send (ident "Y") (bit-and (ident "a") (ident "b")))))))))))
  (module "AndGatePRS" (exports (ident "AndGate"))
    (reveal (ident "T") (process
      (prs "A & B -> Y+\n~A | ~B -> Y-")))))
>>>>>>> origin/csp-decomposition
