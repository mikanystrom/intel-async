(cast3-file
  (interface "Clean"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "Clean" (exports "Clean")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl-init "y" (sbits-type (int-lit 8)) (int-lit 100)) (var-decl-init "z" (nat-type (int-lit 10) (int-lit 99)) (int-lit 50)) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))
