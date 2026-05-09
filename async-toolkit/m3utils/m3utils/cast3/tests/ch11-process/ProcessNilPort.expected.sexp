(cast3-file
  (interface "ProcessNilPort"
    (type-opaque T (process-type
        (port Trigger - (nil-type))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcessNilPort" (exports "ProcessNilPort")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id count) (integer #f #f 8 (0 255)) none)) (assign (id count) 0) (do
          (#t (sequence (recv-discard (id Trigger)) (assign (id count) (+ (id count) 1)) (send (id R) (id count)))))))))))
