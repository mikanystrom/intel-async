(cast3-file
  (module "Hello" (exports "Hello")
    (reveal (ident "T") (process
      (chp
        (print (string-lit "hello, world!")))))))
