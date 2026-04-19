(cast3-file
  (interface "RelCompare"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "RelCompare" (exports "RelCompare")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (add (add (b2i (lt (ident "x") (int-lit 10))) (mul (b2i (gt (ident "x") (int-lit 5))) (int-lit 2))) (mul (b2i (le (ident "x") (int-lit 10))) (int-lit 4))) (mul (b2i (ge (ident "x") (int-lit 5))) (int-lit 8))))))))))))
