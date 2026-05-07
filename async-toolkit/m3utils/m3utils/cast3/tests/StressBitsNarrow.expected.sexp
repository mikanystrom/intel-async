(cast3-file
  (interface "StressBitsNarrow"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "StressBitsNarrow" (exports "StressBitsNarrow")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id wide) (integer #f #f 16 ()) none)) (var1 (decl1 (id narrow) (integer #f #f 8 ()) none)) (sequence (assign (id wide) 1000) (assign (id narrow) (id wide)) (send (id R) (id narrow)))))))))
