(cast3-file
  (interface "E2eGhostSeq"
    (type-opaque "T" (process-type)))
  (module "E2eGhostSeq" (exports "E2eGhostSeq")
    (reveal "T" (process
      (chp
        (seq (ghost-var-decl "history" (seq-type (nat-unbounded))) (ghost-var-decl "m" (map-type (nat-unbounded) (nat-unbounded))) (ghost-var-decl "opt" (option-type (nat-unbounded))) (print (string-lit "ghost types parsed"))))))))
