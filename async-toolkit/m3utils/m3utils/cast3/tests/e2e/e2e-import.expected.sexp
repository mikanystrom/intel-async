(cast3-file
  (interface "Defs"
    (const-def "WIDTH" (int-lit 8))
    (const-def "MASK" (sub (exp (int-lit 2) (ident "WIDTH")) (int-lit 1)))
    (type-def "word" (bits-type (ident "WIDTH"))))
  (interface "ImportTest"
    (import "Defs")
    (type-opaque "T" (process-type
        (port "R" + (qualified-type "Defs" "word")))))
  (module "ImportTest" (exports "ImportTest")
    (import "Defs")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (qualified-type "Defs" "word")) (assign (ident "x") (field-access (ident "Defs") "MASK")) (assert (eq (ident "x") (int-lit 255)) (string-lit "MASK should be 255")) (print (ident "x")) (send (ident "R") (ident "x"))))))))
