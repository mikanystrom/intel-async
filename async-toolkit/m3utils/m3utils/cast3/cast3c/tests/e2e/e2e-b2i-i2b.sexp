(cast3-file
  (interface "E2eB2iI2b"
    (type-opaque "T" (process-type)))
  (module "E2eB2iI2b" (exports "E2eB2iI2b")
    (reveal "T" (process
      (chp
        (seq (print (call (ident "b2i") (bool-lit #t))) (print (call (ident "b2i") (bool-lit #f))) (print (call (ident "b2i") (gt (int-lit 3) (int-lit 1)))) (print (call (ident "b2i") (gt (int-lit 1) (int-lit 3))))))))))
