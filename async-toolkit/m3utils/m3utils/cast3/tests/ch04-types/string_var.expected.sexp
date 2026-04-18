(cast3-file
  (interface "StringVar"
)
  (module "StringVar" (exports "StringVar")
    (reveal "T" (process
      (chp
        (seq (var-decl "msg" (string-type)) (chp-block (seq (assign (ident "msg") (string-lit "hello")) (assign (ident "msg") (add (ident "msg") (string-lit " world")))))))))))
