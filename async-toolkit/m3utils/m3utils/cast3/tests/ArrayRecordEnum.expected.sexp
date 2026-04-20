(cast3-file
  (interface "ArrayRecordEnum"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "pixel" (record-type
        (field "c" (ident "color"))
        (field "alpha" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "Idx" - (nat-sugar-type (int-lit 4)))
        (port "Pix" + (ident "pixel")))))
  (module "ArrayRecordEnum" (exports "ArrayRecordEnum")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "buf" (array-type (int-lit 0) (int-lit 15) (ident "pixel"))) (var-decl "i" (nat-sugar-type (int-lit 4))) (loop
          (seq (recv (ident "Idx") (ident "i")) (send (ident "Pix") (array-access (ident "buf") (ident "i"))))))))))))
