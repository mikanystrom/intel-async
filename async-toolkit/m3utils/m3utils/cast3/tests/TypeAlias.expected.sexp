(cast3-file
  (interface "TypeAlias"
    (type-def "byte" (nat-sugar-type (int-lit 8)))
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "addr" (nat-type (int-lit 0) (int-lit 65535)))
    (type-def "flag" (bool-type))
    (type-opaque "T" (process-type
        (port "A" - (named-type "byte"))
        (port "W" + (named-type "word")))))
  (module "TypeAlias" (exports "TypeAlias")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (named-type "byte")) (var-decl "w" (named-type "word")) (var-decl "f" (named-type "flag")) (assign (ident "f") (bool-lit #t)) (loop
          (seq (recv (ident "A") (ident "a")) (assign (ident "w") (ident "a")) (sel
                (guard (ident "f")
                  (send (ident "R") (ident "w"))))))))))))
