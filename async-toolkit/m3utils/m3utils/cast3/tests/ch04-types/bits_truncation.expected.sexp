(cast3-file
  (interface "BitsTruncation"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BitsTruncation" (exports "BitsTruncation")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (sequence (assign (id b) 300) (send (id R) (id b)))))))))
