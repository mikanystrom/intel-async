(cast3-file
  (interface "BoolOrd"
    (type-def "state" (enum-type "idle" "busy" "done"))
    (type-opaque "T" (process-type
        (port "A" - (bool-type))
        (port "R" + (bool-type))
        (port "O" + (nat-sugar-type (int-lit 8))))))
  (module "BoolOrd" (exports "BoolOrd")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (var-decl "s" (named-type "state")) (loop
          (seq (recv (ident "A") (ident "a")) (assign (ident "b") (ident "a")) (send (ident "R") (ident "b")) (assign (ident "b") (bit-not (ident "a"))) (send (ident "R") (ident "b")) (assign (ident "s") (val (int-lit 1) (named-type "state"))) (send (ident "O") (ord (ident "s")))))))))))
