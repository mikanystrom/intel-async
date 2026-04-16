(cast3-file
  (interface "F15MultiRecv"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "F15MultiRecv" (exports "F15MultiRecv")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (send (ident "R") (add (ident "a") (ident "b")))))))))
