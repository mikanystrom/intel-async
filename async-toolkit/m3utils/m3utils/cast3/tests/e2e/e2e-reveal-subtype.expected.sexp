(cast3-file
  (interface "Parent"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (interface "Child"
    (import (id Parent))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (reveal-partial (id T) (member-access (id Parent) T)))
  (module "Child" (exports "Child")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id y) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (assign (id y) (+ (id x) 1)) (eval (apply (id assert) (== (id y) (+ (id x) 1)) "increment correct")) (send (id R) (id y)))))))))))
