(cast3-file
  (interface "Source"
    (type-opaque T (process-type
        (port Out + (integer #f #f 8 (0 255))))))
  (interface "Stage"
    (type-opaque T (process-type
        (port In - (integer #f #f 8 (0 255)))
        (port Out + (integer #f #f 8 (0 255))))))
  (interface "Sink"
    (type-opaque T (process-type
        (port In - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (interface "Pipeline"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "Source" (exports "Source")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id i) (integer #f #f 8 (0 255)) none)) (sequence (assign (id i) 10) (send (id Out) (id i)) (assign (id i) 20) (send (id Out) (id i)) (assign (id i) 30) (send (id Out) (id i))))))))
  (module "Stage" (exports "Stage")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id y) (integer #f #f 8 (0 255)) none)) (sequence (recv (id In) (id x)) (assign (id y) (+ (id x) 1)) (eval (apply (id assert) (== (id y) (+ (id x) 1)) "stage increment")) (send (id Out) (id y))))))))))
  (module "Sink" (exports "Sink")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id v1) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id v2) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id v3) (integer #f #f 8 (0 255)) none)) (sequence (recv (id In) (id v1)) (eval (apply (id assert) (== (id v1) 11) "first value 10+1=11")) (eval (apply (id print) (id v1))) (recv (id In) (id v2)) (eval (apply (id assert) (== (id v2) 21) "second value 20+1=21")) (eval (apply (id print) (id v2))) (recv (id In) (id v3)) (eval (apply (id assert) (== (id v3) 31) "third value 30+1=31")) (eval (apply (id print) (id v3))) (send (id R) (id v3))))))))
  (module "Pipeline" (exports "Pipeline")
    (reveal (id T) (process
      (subcells
        (chan-decl c1 (slack 1))
        (chan-decl c2 (slack 1))
        (instance src (instantiated-type (member-access (id Source) T) (actuals (id c1))))
        (instance mid (instantiated-type (member-access (id Stage) T) (actuals (id c1) (id c2))))
        (instance sink (instantiated-type (member-access (id Sink) T) (actuals (id c2) (id R)))))))))
