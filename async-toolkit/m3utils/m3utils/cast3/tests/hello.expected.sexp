(cast3-file
  (module "Hello" (exports "Hello")
    (reveal (id T) (process
      (chp
        (eval (apply (id print) "hello, world!")))))))
