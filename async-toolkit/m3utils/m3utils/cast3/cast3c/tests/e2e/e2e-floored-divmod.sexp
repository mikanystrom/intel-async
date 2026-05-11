(cast3-file
  (interface "E2eFlooredDivmod"
    (type-opaque "T" (process-type)))
  (module "E2eFlooredDivmod" (exports "E2eFlooredDivmod")
    (reveal "T" (process
      (chp
        (seq (print (div (int-lit 7) (int-lit 3))) (print (mod (int-lit 7) (int-lit 3))) (print (div (sub (int-lit 0) (int-lit 7)) (int-lit 3))) (print (mod (sub (int-lit 0) (int-lit 7)) (int-lit 3)))))))))
