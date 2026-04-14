(cast3-file
  (interface "GhostOptionTest"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 32)))
        (port "R" + (bits-type (int-lit 32)))))
    (ghost-var "pending" (option-type (bits-type (int-lit 32)))))
  (module "GhostOptionTest" (exports "GhostOptionTest")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 32))) (ghost-var-decl "p" (option-type (bits-type (int-lit 32)))) (chp-block (seq (ghost-assign (ident "p") (none)) (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "p") (some (ident "x"))) (send (ident "R") (ident "x")) (ghost-assign (ident "p") (none))))))))))))
