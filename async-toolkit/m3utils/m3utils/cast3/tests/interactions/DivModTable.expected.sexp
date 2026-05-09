(cast3-file
  (interface "DivModTable"
    (type-opaque T (process-type
        (port R + (integer #f #t () ())))))
  (module "DivModTable" (exports "DivModTable")
    (reveal (id T) (process
      (chp
        (sequence (send (id R) (/ 7 2)) (send (id R) (% 7 2)) (send (id R) (/ (- 7) 2)) (send (id R) (% (- 7) 2)) (send (id R) (/ 7 (- 2))) (send (id R) (% 7 (- 2))) (send (id R) (/ (- 7) (- 2))) (send (id R) (% (- 7) (- 2)))))))))
