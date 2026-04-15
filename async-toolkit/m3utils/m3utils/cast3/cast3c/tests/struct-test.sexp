(cast3-file
  (interface "StructTest"
    (type-def "pair" (record-type
        (field "hi" (bits-type (int-lit 4)))
        (field "lo" (bits-type (int-lit 4)))))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "StructTest" (exports "StructTest")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "p" (named-type "pair")) (recv (ident "L") (ident "x")) (assign (ident "p") (unpack (ident "x"))) (var-decl "tmp" (bits-type (int-lit 4))) (assign (ident "tmp") (field-access (ident "p") "hi")) (assign (field-access (ident "p") "hi") (field-access (ident "p") "lo")) (assign (field-access (ident "p") "lo") (ident "tmp")) (send (ident "R") (pack (ident "p"))))))))))
