(cast3-file
  (interface "E2eGhostOption"
    (type-opaque "T" (process-type)))
  (module "E2eGhostOption" (exports "E2eGhostOption")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "pending" (option-type (nat-unbounded))) (print (string-lit "option declared"))))))))
