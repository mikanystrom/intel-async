(cast3-file
  (module "SubrangeOverflow" (exports "SubrangeOverflow")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 4 (0 10)) none)) (sequence (assign (id x) 11) skip)))))))
