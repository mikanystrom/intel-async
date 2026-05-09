(cast3-file
  (interface "B2iTrue"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "B2iTrue" (exports "B2iTrue")
    (reveal (id T) (process
      (chp
        (sequence (send (id R) (apply (id b2i) #t)) (send (id R) (apply (id b2i) #f))))))))
