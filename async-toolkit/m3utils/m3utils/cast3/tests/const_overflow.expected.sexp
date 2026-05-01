(cast3-file
  (interface "ConstOverflow"
    (type-def "small" (integer #f #f 7 (0 99)))
    (const-def "MAX" 100)
    (type-opaque "T" (process-type
        (port "R" + (id small)))))
  (module "ConstOverflow" (exports "ConstOverflow")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (id small)) (sequence (assign (id x) (id MAX)) (send (id R) (id x))))))))))
