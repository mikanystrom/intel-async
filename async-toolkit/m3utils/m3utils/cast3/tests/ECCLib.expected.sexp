(cast3-file
  (interface "ECCLib"
    (func-def "hamming_r"
      (formals (formal "n" - (integer #f #f () ())))
      (integer #f #f () ())
      (seq (var-decl "r" (integer #f #f () ())) (seq (assign (id r) 1) (sel
                (guard (> (id n) 2)
                  (assign (id r) 2))) (sel
                (guard (> (id n) 4)
                  (assign (id r) 3))) (sel
                (guard (> (id n) 11)
                  (assign (id r) 4))) (sel
                (guard (> (id n) 26)
                  (assign (id r) 5))) (sel
                (guard (> (id n) 57)
                  (assign (id r) 6))) (sel
                (guard (> (id n) 120)
                  (assign (id r) 7))) (assign (id hamming_r) (id r)))))
    (const-def "DATA_BITS" 64)
    (const-def "CHECK_BITS" (apply (id hamming_r) (id DATA_BITS)))
    (const-def "TOTAL_BITS" (+ (id DATA_BITS) (id CHECK_BITS))))
  (generic-interface "ECCEncoder" (params (param-nat "D") (param-nat "C"))
    (type-def "codeword" (record-type
        (field "data" (integer #f #f (id D) ()))
        (field "check" (integer #f #f (id C) ()))))
    (type-opaque "T" (process-type
        (port "DataIn" - (integer #f #f (id D) ()))
        (port "CodeOut" + (id codeword)))))
  (module "ECCEncoder" (exports "ECCEncoder")
    (reveal (id T) (process
      (chp
        (loop
          (chp-block (seq (var-decl "din" (integer #f #f (id D) ())) (var-decl "cw" (id codeword)) (seq (recv (id DataIn) (id din)) (assign (member-access (id cw) data) (id din)) (assign (member-access (id cw) check) (^ (bits (id din) (- (id C) 1) 0) (bits (id din) (- (id D) 1) (- (id D) (id C))))) (send (id CodeOut) (id cw)))))))))))
