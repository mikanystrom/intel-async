(cast3-file
  (interface "MultiProvider"
    (type-opaque "T" (process-type
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "MultiProvider" (exports "MultiProvider")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (nat-sugar-type (int-lit 8))) (seq (assign (ident "n") (int-lit 42)) (send (ident "Out") (ident "n"))))))))))
