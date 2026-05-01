(cast3-file
  (module "SubrangeOverflow" (exports "SubrangeOverflow")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 4 (0 10))) (sequence (assign (id x) 11) skip))))))))
