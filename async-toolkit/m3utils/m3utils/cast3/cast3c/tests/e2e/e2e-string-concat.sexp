(cast3-file
  (interface "E2eStringConcat"
    (type-opaque "T" (process-type)))
  (module "E2eStringConcat" (exports "E2eStringConcat")
    (reveal "T" (process
      (chp
        (seq (print (string-lit "hello")) (print (string-lit "world")) (print (string-lit "done"))))))))
