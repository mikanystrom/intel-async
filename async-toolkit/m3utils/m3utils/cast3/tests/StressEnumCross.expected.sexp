(cast3-file
  (interface "StressEnumCross"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "size" (enum-type "small" "medium" "large"))
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "StressEnumCross" (exports "StressEnumCross")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "c" (ident "color")) (var-decl "s" (ident "size")) (seq (assign (ident "c") (field-access (ident "color") "red")) (assign (ident "s") (ident "c")) (send (ident "R") (bool-lit #t))))))))))
