(cast3-file
  (interface "BuiltinAbs"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BuiltinAbs" (exports "BuiltinAbs")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (int-type (neg (int-lit 128)) (int-lit 127))) (var-decl "y" (bits-type (int-lit 8))) (seq (assign (ident "x") (neg (int-lit 42))) (assign (ident "y") (call "abs" (ident "x"))) (send (ident "R") (ident "y"))))))))))
