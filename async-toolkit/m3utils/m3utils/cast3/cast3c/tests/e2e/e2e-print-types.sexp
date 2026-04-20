(cast3-file
  (interface "E2ePrintTypes"
    (type-opaque "T" (process-type)))
  (module "E2ePrintTypes" (exports "E2ePrintTypes")
    (reveal "T" (process
      (chp
        (seq (print (int-lit 42)) (print (int-lit 0)) (print (string-lit "hello")) (print (bool-lit #t)) (print (bool-lit #f)) (print (int-lit 255))))))))
