(cast3-file
  (interface "DivModTable"
    (type-opaque "T" (process-type
        (port "R" + (int-unbounded)))))
  (module "DivModTable" (exports "DivModTable")
    (reveal "(ident "T")" (process
      (chp
        (seq (send (ident "R") (div (int-lit 7) (int-lit 2))) (send (ident "R") (mod (int-lit 7) (int-lit 2))) (send (ident "R") (div (neg (int-lit 7)) (int-lit 2))) (send (ident "R") (mod (neg (int-lit 7)) (int-lit 2))) (send (ident "R") (div (int-lit 7) (neg (int-lit 2)))) (send (ident "R") (mod (int-lit 7) (neg (int-lit 2)))) (send (ident "R") (div (neg (int-lit 7)) (neg (int-lit 2)))) (send (ident "R") (mod (neg (int-lit 7)) (neg (int-lit 2))))))))))
