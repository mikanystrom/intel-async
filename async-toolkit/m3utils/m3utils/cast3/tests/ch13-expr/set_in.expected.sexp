(cast3-file
  (interface "SetIn"
    (type-def "opfield" (enum-type "ADD" "SUB" "MUL" "DIV"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "SetIn" (exports "SetIn")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id op) (id opfield) none)) (sequence (recv (id L) (id x)) (assign (id op) (val (& (id x) 3) (id opfield))) (if
                ((set-member (id op) (set-literal (id opfield) "opfield.ADD" "opfield.SUB"))
                  (send (id R) 1))
                (else
                  (send (id R) 0))))))))))
