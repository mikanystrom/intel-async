(cast3-file
  (interface "FSMDecode"
    (type-def "state" (enum-type "idle" "run" "halt"))
    (type-def "state_bits" (represents-type (id state) (encoding-named "ord")))
    (type-opaque "T" (process-type
        (port "Raw" - (integer #f #f 2 ()))
        (port "S" + (id state))
        (port "Valid" + (boolean #f)))))
  (module "FSMDecode" (exports "FSMDecode")
    (reveal (id T) (process
      (chp
        (do
          (sequence (var1 (decl1 (id raw) (integer #f #f 2 ()) none)) (sequence (recv (id Raw) (id raw)) (nondet-if
                ((<= (id raw) 2)
                  (sequence (send (id S) (decode (id raw) (id state))) (send (id Valid) #t)))
                ((> (id raw) 2)
                  (send (id Valid) #f)))))))))))
