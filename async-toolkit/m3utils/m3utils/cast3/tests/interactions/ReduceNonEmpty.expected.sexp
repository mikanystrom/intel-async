(cast3-file
  (interface "ReduceNonEmpty"
    (type-opaque "T" (process-type
        (port "R" + (nat-unbounded)))))
  (module "ReduceNonEmpty" (exports "ReduceNonEmpty")
    (reveal "(ident "T")" (process
      (chp
        (seq (send (ident "R") (reduce-add "i" (range (int-lit 0) (sub (int-lit 5) (int-lit 1))) (ident "i"))) (send (ident "R") (reduce-mul "i" (range (int-lit 1) (int-lit 4)) (ident "i"))) (send (ident "R") (reduce-and "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (ident "i"))) (send (ident "R") (reduce-or "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (ident "i"))) (send (ident "R") (reduce-xor "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (ident "i")))))))))
