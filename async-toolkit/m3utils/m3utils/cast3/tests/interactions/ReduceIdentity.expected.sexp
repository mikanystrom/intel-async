(cast3-file
  (interface "ReduceIdentity"
    (type-opaque "T" (process-type
        (port "R" + (nat-unbounded)))))
  (module "ReduceIdentity" (exports "ReduceIdentity")
    (reveal "(ident "T")" (process
      (chp
        (seq (send (ident "R") (reduce-add "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i"))) (send (ident "R") (reduce-mul "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i"))) (send (ident "R") (reduce-and "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i"))) (send (ident "R") (reduce-or "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i"))) (send (ident "R") (reduce-xor "i" (range (int-lit 0) (sub (int-lit 0) (int-lit 1))) (ident "i")))))))))
