(cast3-file
  (interface "StressEnumCross"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "size" (enum-type "small" "medium" "large"))
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "StressEnumCross" (exports "StressEnumCross")
    (reveal "T" (process
      (chp
        (seq (var-decl "c" (named-type "color")) (var-decl "s" (named-type "size")) (chp-block (seq (assign (ident "c") (ident "red")) (assign (ident "s") (ident "c")) (send (ident "R") (bool-lit #t))))))))))
