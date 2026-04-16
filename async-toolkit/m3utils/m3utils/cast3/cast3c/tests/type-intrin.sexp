(cast3-file
  (interface "TypeIntrin"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "byte" (bits-type (int-lit 8)))
    (type-def "color" (enum-type "RED" "GREEN" "BLUE" "YELLOW"))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 32))))))
  (module "TypeIntrin" (exports "TypeIntrin")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 32))) (assign (ident "x") (bitsize (named-type "word"))) (send (ident "R") (ident "x")) (assign (ident "x") (bytesize (named-type "word"))) (send (ident "R") (ident "x")) (assign (ident "x") (bitsize (named-type "byte"))) (send (ident "R") (ident "x")) (assign (ident "x") (bytesize (named-type "byte"))) (send (ident "R") (ident "x")) (assign (ident "x") (last (bits-type (int-lit 8)))) (send (ident "R") (ident "x")) (assign (ident "x") (first (nat-type (int-lit 4) (int-lit 10)))) (send (ident "R") (ident "x")) (assign (ident "x") (last (nat-type (int-lit 4) (int-lit 10)))) (send (ident "R") (ident "x")) (assign (ident "x") (succ (ident "x"))) (send (ident "R") (ident "x")) (assign (ident "x") (pred (ident "x"))) (send (ident "R") (ident "x")) (assign (ident "x") (val (int-lit 3) (bits-type (int-lit 32)))) (send (ident "R") (ident "x")) (assign (ident "x") (first (named-type "color"))) (send (ident "R") (ident "x")) (assign (ident "x") (last (named-type "color"))) (send (ident "R") (ident "x")) (assign (ident "x") (val (int-lit 2) (named-type "color"))) (send (ident "R") (ident "x")) (assign (ident "x") (bitsize (named-type "color")))))))))
