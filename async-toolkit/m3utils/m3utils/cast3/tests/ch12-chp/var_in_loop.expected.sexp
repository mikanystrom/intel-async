(cast3-file
  (interface "VarInLoop"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "VarInLoop" (exports "VarInLoop")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
