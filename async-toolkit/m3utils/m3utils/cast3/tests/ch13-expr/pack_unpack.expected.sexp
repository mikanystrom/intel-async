(cast3-file
  (interface "PackUnpack"
    (type-def "fields" (record-type
        (field "a" (bits-type (int-lit 4)))
        (field "b" (bits-type (int-lit 4)))))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PackUnpack" (exports "PackUnpack")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "f" (ident "fields")) (var-decl "w" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "w")) (assign (ident "f") (unpack (ident "w") (ident "fields"))) (assign (field-access (ident "f") "a") (add (field-access (ident "f") "a") (int-lit 1))) (send (ident "R") (call "pack" (ident "f")))))))))))
