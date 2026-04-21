(cast3-file
  (interface "E2eConditional"
    (type-opaque "T" (process-type)))
  (module "E2eConditional" (exports "E2eConditional")
    (reveal "T" (process
      (chp
        (seq (print (cond-expr (bool-lit #t) (int-lit 42) (int-lit 0))) (print (cond-expr (bool-lit #f) (int-lit 0) (int-lit 99))) (print (cond-expr (eq (int-lit 10) (int-lit 10)) (int-lit 1) (int-lit 0))) (print (cond-expr (ne (int-lit 10) (int-lit 20)) (int-lit 1) (int-lit 0)))))))))
