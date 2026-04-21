(cast3-file
  (interface "E2eAssertValue"
    (type-opaque "T" (process-type)))
  (module "E2eAssertValue" (exports "E2eAssertValue")
    (reveal "T" (process
      (chp
        (seq (assert (eq (add (int-lit 2) (int-lit 3)) (int-lit 5))) (assert (eq (mul (int-lit 10) (int-lit 10)) (int-lit 100))) (assert (bit-and (int-lit 255) (eq (int-lit 15) (int-lit 15)))) (assert (eq (lshift (int-lit 1) (int-lit 8)) (int-lit 256))) (print (string-lit "value asserts ok"))))))))
