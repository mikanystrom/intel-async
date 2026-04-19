(cast3-file
  (interface "LoopForever"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "LoopForever" (exports "LoopForever")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
