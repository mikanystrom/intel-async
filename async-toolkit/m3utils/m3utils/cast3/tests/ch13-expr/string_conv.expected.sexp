(cast3-file
  (interface "StringConvTest"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "StringConvTest" (exports "StringConvTest")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "s" (string-type)) (seq (assign (ident "s") (string-conv (int-lit 42) (int-lit 8))) (print (ident "s"))))))))))
