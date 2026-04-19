(cast3-file
  (interface "VarInLoop"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "VarInLoop" (exports "VarInLoop")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
