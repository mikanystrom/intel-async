(cast3-file
  (interface "ECCLib"
    (func-def hamming_r
      (formals (formal "n" - (integer #f #f () ())))
      (integer #f #f () ())
      (sequence (var1 (decl1 (id r) (integer #f #f () ()) none)) (sequence (assign (id r) 1) (nondet-if
                (guard (> (id n) 2)
                  (assign (id r) 2))) (nondet-if
                (guard (> (id n) 4)
                  (assign (id r) 3))) (nondet-if
                (guard (> (id n) 11)
                  (assign (id r) 4))) (nondet-if
                (guard (> (id n) 26)
                  (assign (id r) 5))) (nondet-if
                (guard (> (id n) 57)
                  (assign (id r) 6))) (nondet-if
                (guard (> (id n) 120)
                  (assign (id r) 7))) (assign (id hamming_r) (id r)))))
    (const-def DATA_BITS 64)
    (const-def CHECK_BITS (apply (id hamming_r) (id DATA_BITS)))
    (const-def TOTAL_BITS (+ (id DATA_BITS) (id CHECK_BITS))))
  (generic-interface "ECCEncoder" (params (param-nat D) (param-nat C))
    (type-def codeword (record-type
        (field "data" (integer #f #f (id D) ()))
        (field "check" (integer #f #f (id C) ()))))
    (type-opaque T (process-type
        (port DataIn - (integer #f #f (id D) ()))
        (port CodeOut + (id codeword)))))
  (module "ECCEncoder" (exports "ECCEncoder")
    (reveal (id T) (process
      (chp
        (do
          (sequence (var1 (decl1 (id din) (integer #f #f (id D) ()) none)) (var1 (decl1 (id cw) (id codeword) none)) (sequence (recv (id DataIn) (id din)) (assign (member-access (id cw) data) (id din)) (assign (member-access (id cw) check) (^ (bits (id din) (- (id C) 1) 0) (bits (id din) (- (id D) 1) (- (id D) (id C))))) (send (id CodeOut) (id cw))))))))))
