(cast3-file
  (interface "RelCompare"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "RelCompare" (exports "RelCompare")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (add (add (call "b2i" (lt (ident "x") (int-lit 10))) (mul (call "b2i" (gt (ident "x") (int-lit 5))) (int-lit 2))) (mul (call "b2i" (le (ident "x") (int-lit 10))) (int-lit 4))) (mul (call "b2i" (ge (ident "x") (int-lit 5))) (int-lit 8))))))))))))
