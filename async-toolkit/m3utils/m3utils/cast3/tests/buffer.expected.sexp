(cast3-file
  (interface "Buffer"
    (type-opaque "T"
      (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "Buffer" (exports "Buffer")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "x" (nat-sugar-type (int-lit 8)))
            (recv (ident "L") (ident "x"))
            (send (ident "R") (ident "x")))))))))
