(cast3-file
  (interface "Bits0"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 0))))))
  (module "Bits0" (exports "Bits0")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (sbits-type (int-lit 0))) (var-decl-init "y" (nat-sugar-type (int-lit 0)) (int-lit 0)) (var-decl "z" (nat-type (int-lit 5) (int-lit 5))) (assign (ident "x") (int-lit 0)) (assign (ident "z") (int-lit 5)) (send (ident "R") (int-lit 0))))))))
