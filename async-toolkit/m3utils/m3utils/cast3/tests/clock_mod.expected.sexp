(cast3-file
  (generic-interface "Ring" (params (param-nat M))
    (type-def T (integer #f #f () (0 (- (id M) 1))))
    (func-def add
      (formals (formal "a" - (id T)) (formal "b" - (id T)))
      (id T)
      (assign (id add) (% (+ (id a) (id b)) (id M))))
    (func-def sub
      (formals (formal "a" - (id T)) (formal "b" - (id T)))
      (id T)
      (assign (id sub) (% (+ (- (id a) (id b)) (id M)) (id M)))))
  (interface-inst "Mod60" (instantiated-type (id Ring) (actuals 60))
)
  (interface-inst "Mod24" (instantiated-type (id Ring) (actuals 24))
)
  (interface "Clock"
    (type-opaque T (process-type
        (port Seconds + (integer #f #f 6 (0 59)))
        (port Minutes + (integer #f #f 6 (0 59)))
        (port Hours + (integer #f #f 5 (0 23))))))
  (module "Clock" (exports "Clock")
    (import (id Mod60))
    (import (id Mod24))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id s) (member-access (id Mod60) T) none)) (var1 (decl1 (id m) (member-access (id Mod60) T) none)) (var1 (decl1 (id h) (member-access (id Mod24) T) none)) (sequence (assign (id s) 0) (assign (id m) 0) (assign (id h) 0) (do
          (#t (sequence (parallel (send (id Seconds) (id s)) (send (id Minutes) (id m)) (send (id Hours) (id h))) (assign (id s) (apply (member-access (id Mod60) add) (id s) 1)) (nondet-if
                ((== (id s) 0)
                  (sequence (assign (id m) (apply (member-access (id Mod60) add) (id m) 1)) (nondet-if
                ((== (id m) 0)
                  (assign (id h) (apply (member-access (id Mod24) add) (id h) 1)))
                ((!= (id m) 0)
                  skip))))
                ((!= (id s) 0)
                  skip))))))))))))
