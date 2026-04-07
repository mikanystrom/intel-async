(cast3-file
  (module "Hello" (exports "Hello")
    (reveal "T" (process
      (chp
        (print (string-lit "hello, world!")))))))
