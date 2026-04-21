(cast3-file
  (interface "E2eShifts"
    (type-opaque "T" (process-type)))
  (module "E2eShifts" (exports "E2eShifts")
    (reveal "T" (process
      (chp
        (seq (print (lshift (int-lit 1) (int-lit 4))) (print (rshift (int-lit 255) (int-lit 4))) (print (lshift (int-lit 0) (int-lit 0))) (print (rshift (int-lit 128) (int-lit 7)))))))))
