(cast3-file
  (interface "EnumCrossCompare"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "fruit" (enum-type "apple" "banana" "cherry"))
    (type-opaque "T" (process-type
        (port "C" - (id color))
        (port "F" - (id fruit))
        (port "R" + (boolean #f)))))
  (module "EnumCrossCompare" (exports "EnumCrossCompare")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "c" (id color)) (var-decl "f" (id fruit)) (sequence (recv (id C) (id c)) (recv (id F) (id f)) (send (id R) (== (id c) (id f)))))))))))
