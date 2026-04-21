(cast3-file
  (interface "BuiltinMinMax"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BuiltinMinMax" (exports "BuiltinMinMax")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (var-decl "c" (bits-type (int-lit 8))) (seq (assign (ident "a") (int-lit 10)) (assign (ident "b") (int-lit 20)) (assign (ident "c") (call "min" (ident "a") (ident "b"))) (send (ident "R") (ident "c"))))))))))
