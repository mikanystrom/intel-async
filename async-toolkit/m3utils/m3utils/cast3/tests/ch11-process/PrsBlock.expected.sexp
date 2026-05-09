(cast3-file
  (interface "PrsBlock"
    (type-opaque T (process-type
        (port A - (integer #f #f 1 ()))
        (port B - (integer #f #f 1 ()))
        (port Y + (integer #f #f 1 ())))))
  (module "PrsBlock" (exports "PrsBlock")
    (reveal (id T) (process
      (prs A & B -> Y+
~A | ~B -> Y-)))))
