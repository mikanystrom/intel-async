(cast3-file
  (interface "E2eComparison"
    (type-opaque "T" (process-type)))
  (module "E2eComparison" (exports "E2eComparison")
    (reveal "T" (process
      (chp
        (seq (print (add (int-lit 3) (int-lit 4))) (print (sub (int-lit 10) (int-lit 3))) (print (mul (int-lit 5) (int-lit 6))) (print (div (int-lit 100) (int-lit 7))) (print (mod (int-lit 100) (int-lit 7)))))))))
