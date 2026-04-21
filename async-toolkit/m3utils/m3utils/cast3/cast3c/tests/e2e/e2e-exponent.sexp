(cast3-file
  (interface "E2eExponent"
    (type-opaque "T" (process-type)))
  (module "E2eExponent" (exports "E2eExponent")
    (reveal "T" (process
      (chp
        (seq (print (exp (int-lit 2) (int-lit 0))) (print (exp (int-lit 2) (int-lit 8))) (print (exp (int-lit 3) (int-lit 3))) (print (exp (int-lit 10) (int-lit 1)))))))))
