(cast3-file
  (module "SubrangeOverflow" (exports "SubrangeOverflow")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 4 (0 10))) (seq (assign (id x) 11) (skip)))))))))
