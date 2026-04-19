(cast3-file
  (interface "ArithModFloored"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "ArithModFloored" (exports "ArithModFloored")
    (reveal "T" (process
      (chp
        (seq (var-decl "r" (bits-type (int-lit 16))) (chp-block (seq (assign (ident "r") (floored-mod (int-lit 7) (int-lit 2))) (send (ident "R") (ident "r"))))))))))
