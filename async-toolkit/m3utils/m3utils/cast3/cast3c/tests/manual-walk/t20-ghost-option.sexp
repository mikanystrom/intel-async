(cast3-file
  (interface "T20GhostOption"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "T20GhostOption" (exports "T20GhostOption")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "opt" (option-type (nat-unbounded))) (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x"))))))))
