(cast3-file
  (interface "ArithModFloored"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "ArithModFloored" (exports "ArithModFloored")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "r" (bits-type (int-lit 16))) (seq (assign (ident "r") (floored-mod (int-lit 7) (int-lit 2))) (send (ident "R") (ident "r"))))))))))
