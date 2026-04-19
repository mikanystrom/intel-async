(cast3-file
  (interface "ArrayRecordEnum"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "pixel" (record-type
        (field "c" (named-type "color"))
        (field "alpha" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "Idx" - (nat-sugar-type (int-lit 4)))
        (port "Pix" + (named-type "pixel")))))
  (module "ArrayRecordEnum" (exports "ArrayRecordEnum")
    (reveal "T" (process
      (chp
        (seq (var-decl "buf" (array-type (int-lit 0) (int-lit 15) (named-type "pixel"))) (var-decl "i" (nat-sugar-type (int-lit 4))) (loop
          (seq (recv (ident "Idx") (ident "i")) (send (ident "Pix") (array-access (ident "buf") (ident "i")))))))))))
