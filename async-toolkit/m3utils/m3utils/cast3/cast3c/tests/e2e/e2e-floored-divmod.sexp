(cast3-file
  (interface "E2eFlooredDivmod"
    (type-opaque "T" (process-type)))
  (module "E2eFlooredDivmod" (exports "E2eFlooredDivmod")
    (reveal "T" (process
      (chp
        (seq (print (floored-div (int-lit 7) (int-lit 3))) (print (floored-mod (int-lit 7) (int-lit 3))) (print (floored-div (sub (int-lit 0) (int-lit 7)) (int-lit 3))) (print (floored-mod (sub (int-lit 0) (int-lit 7)) (int-lit 3)))))))))
