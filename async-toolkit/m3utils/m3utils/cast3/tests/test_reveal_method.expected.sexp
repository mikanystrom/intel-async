(cast3-file
  (interface "Pipe"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 16)))
        (port "R" + (bits-type (int-lit 16))))))
  (module "Pipe" (exports "Pipe")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 16))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
