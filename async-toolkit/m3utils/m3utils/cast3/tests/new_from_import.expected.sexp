(cast3-file
  (interface "DataTypes"
    (type-def "word" (integer #f #f 32 ()))
    (type-def "byte" (integer #f #f 8 (0 255)))
    (const-def "WIDTH" 32))
  (interface "UseFrom"
    (from-import (id DataTypes) "word")
    (type-opaque "T" (process-type
        (port "L" - (id word))
        (port "R" + (id word)))))
  (module "UseFrom" (exports "UseFrom")
    (from-import (id DataTypes) "word")
    (from-import (id DataTypes) (as "WIDTH" "W"))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (id word)) (do
          (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
