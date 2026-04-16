(cast3-file
  (interface "FcspArrays"
    (type-opaque "T" (process-type
        (port "R0" + (nat-sugar-type (int-lit 32)))
        (port "R1" + (nat-sugar-type (int-lit 32))))))
  (module "FcspArrays" (exports "FcspArrays")
    (reveal "T" (process
      (chp
        (loop
          (seq (send (ident "R0") (int-lit 12)) (send (ident "R1") (int-lit 13)) (send (ident "R0") (int-lit 14)) (send (ident "R1") (int-lit 0)))))))))
