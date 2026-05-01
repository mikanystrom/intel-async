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
          (chp-block (sequence (var-decl "raw" (integer #f #f 2 ())) (sequence (recv (id Raw) (id raw)) (nondet-if
                (guard (<= (id raw) 2)
                  (sequence (send (id S) (decode (id raw) (id state))) (send (id Valid) #t)))
                (guard (> (id raw) 2)
                  (send (id Valid) #f))))))))))))
