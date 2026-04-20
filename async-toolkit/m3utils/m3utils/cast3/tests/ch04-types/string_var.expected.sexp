(cast3-file
  (interface "StringVar"
)
  (module "StringVar" (exports "StringVar")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "msg" (string-type)) (seq (assign (ident "msg") (string-lit "hello")) (assign (ident "msg") (add (ident "msg") (string-lit " world")))))))))))
