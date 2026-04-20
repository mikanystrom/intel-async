(cast3-file
  (interface "E2eAssertFail"
    (type-opaque "T" (process-type)))
  (module "E2eAssertFail" (exports "E2eAssertFail")
    (reveal "T" (process
      (chp
        (seq (print (string-lit "before assert")) (assert (bool-lit #f))))))))
