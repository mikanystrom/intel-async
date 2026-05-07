(cast3-file
  (interface "ProcReturnVal"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ProcReturnVal" (exports "ProcReturnVal")
    (func-def "clamp"
      (formals (formal "x" - (integer #f #f () ())) (formal "lo" - (integer #f #f () ())) (formal "hi" - (integer #f #f () ())))
      (integer #f #f () ())
      (sequence (var1 (decl1 (id r) (integer #f #f () ()) none)) (sequence (if
                ((< (id x) (id lo))
                  (assign (id r) (id lo)))
                ((> (id x) (id hi))
                  (assign (id r) (id hi)))
                (else
                  (assign (id r) (id x)))) (assign (id clamp) (id r)))))
    (reveal (id T) (process
      (chp
        (send (id R) (apply (id clamp) 200 10 100)))))))
