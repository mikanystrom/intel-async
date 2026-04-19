(cast3-file
  (interface "E2eBitwise"
    (type-opaque "T" (process-type)))
  (module "E2eBitwise" (exports "E2eBitwise")
    (reveal "T" (process
      (chp
        (seq (print (bit-and (int-lit 255) (int-lit 15))) (print (bit-or (int-lit 240) (int-lit 15))) (print (bit-xor (int-lit 255) (int-lit 170))) (print (bit-and (bit-not (int-lit 0)) (int-lit 255)))))))))
