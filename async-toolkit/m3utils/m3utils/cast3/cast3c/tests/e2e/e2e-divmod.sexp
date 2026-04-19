(cast3-file
  (interface "E2eDivmod"
    (type-opaque "T" (process-type)))
  (module "E2eDivmod" (exports "E2eDivmod")
    (reveal "T" (process
      (chp
        (seq (print (div (int-lit 7) (int-lit 3))) (print (mod (int-lit 7) (int-lit 3))) (print (sub (int-lit 0) (int-lit 7))) (print (sub (int-lit 0) (int-lit 3)))))))))
