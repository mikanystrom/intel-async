(cast3-file
  (interface "E2eAssertPass"
    (type-opaque "T" (process-type)))
  (module "E2eAssertPass" (exports "E2eAssertPass")
    (reveal "T" (process
      (chp
        (seq (assert (bool-lit #t)) (assert (eq (int-lit 1) (int-lit 1))) (assert (ne (int-lit 42) (int-lit 0))) (print (string-lit "all asserts passed"))))))))
