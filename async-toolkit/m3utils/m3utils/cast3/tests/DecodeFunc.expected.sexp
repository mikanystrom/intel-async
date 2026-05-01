(cast3-file
  (interface "DecodeFunc"
    (type-def "op" (enum-type "nop" "add" "sub" "mul"))
    (type-opaque "T" (process-type
        (port "Raw" - (integer #f #f 2 ()))
        (port "Op" + (id op)))))
  (module "DecodeFunc" (exports "DecodeFunc")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "raw" (integer #f #f 2 ())) (var-decl "o" (id op)) (do
          (sequence (recv (id Raw) (id raw)) (assign (id o) (decode (id raw) (id op))) (send (id Op) (id o)))))))))))
