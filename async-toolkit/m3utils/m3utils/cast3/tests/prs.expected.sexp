(cast3-file
  (interface "AndGate"
    (type-opaque "T"
      (process-type
        (port "A" - (bool-type))
        (port "B" - (bool-type))
        (port "Y" + (bool-type)))))
  (module "AndGateBeh" (exports "AndGate")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "a" (bool-type))
            (var-decl "b" (bool-type))
            (par
              (recv (ident "A") (ident "a"))
              (recv (ident "B") (ident "b")))
            (send (ident "Y") (and (ident "a") (ident "b")))))))))
  (module "AndGatePRS" (exports "AndGate")
    (reveal "T" (process
      (prs "A & B -> Y+\n~A | ~B -> Y-")))))
