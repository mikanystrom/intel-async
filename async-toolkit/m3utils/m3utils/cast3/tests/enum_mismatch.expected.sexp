(cast3-file
  (interface "EnumMismatch"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "fruit" (enum-type "apple" "banana" "cherry"))
    (type-opaque "T" (process-type
        (port "C" - (id color))
        (port "F" + (id fruit)))))
  (module "EnumMismatch" (exports "EnumMismatch")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "c" (id color)) (sequence (recv (id C) (id c)) (send (id F) (id c)))))))))))
