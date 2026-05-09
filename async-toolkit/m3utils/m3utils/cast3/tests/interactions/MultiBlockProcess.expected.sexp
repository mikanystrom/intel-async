(cast3-file
  (interface "MultiBlockProcess"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "MultiBlockProcess" (exports "MultiBlockProcess")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (+ (id x) 1)))))))       (subcells
)       (env (named-env basic_test       (chp
        (sequence (send (id L) 10) (sequence (var1 (decl1 (id y) (integer #f #f 8 (0 255)) none)) (sequence (recv (id R) (id y)) (eval (apply (id assert) (== (id y) 11)))))))))))))
