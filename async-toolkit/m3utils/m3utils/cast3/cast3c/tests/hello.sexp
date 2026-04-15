(cast3-file
  (interface "HelloWorld"
    (type-opaque "T" (process-type)))
  (module "HelloWorld" (exports "HelloWorld")
    (reveal "T" (process
      (chp
        (print (string-lit "cast3c says hello!")))))))
