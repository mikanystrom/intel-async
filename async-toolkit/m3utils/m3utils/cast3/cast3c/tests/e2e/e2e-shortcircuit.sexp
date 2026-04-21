(cast3-file
  (interface "E2eShortcircuit"
    (type-opaque "T" (process-type)))
  (module "E2eShortcircuit" (exports "E2eShortcircuit")
    (reveal "T" (process
      (chp
        (seq (print (&& (bool-lit #t) (bool-lit #t))) (print (&& (bool-lit #t) (bool-lit #f))) (print (|| (bool-lit #f) (bool-lit #t))) (print (|| (bool-lit #f) (bool-lit #f)))))))))
