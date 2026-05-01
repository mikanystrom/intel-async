(cast3-file
  (interface "StressEnumCross"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "size" (enum-type "small" "medium" "large"))
    (type-opaque "T" (process-type
        (port "R" + (boolean #f)))))
  (module "StressEnumCross" (exports "StressEnumCross")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "c" (id color)) (var-decl "s" (id size)) (sequence (assign (id c) (member-access (id color) red)) (assign (id s) (id c)) (send (id R) #t)))))))))
