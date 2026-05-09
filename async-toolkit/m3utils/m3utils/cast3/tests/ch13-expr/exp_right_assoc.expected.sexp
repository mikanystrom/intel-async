(cast3-file
  (interface "ExpRightAssoc"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "ExpRightAssoc" (exports "ExpRightAssoc")
    (reveal (id T) (process
      (chp
        (send (id R) (** 2 (** 3 2))))))))
