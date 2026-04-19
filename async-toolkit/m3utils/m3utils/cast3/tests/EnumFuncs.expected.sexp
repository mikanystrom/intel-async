(cast3-file
  (interface "EnumFuncs"
    (type-def "day" (enum-type "mon" "tue" "wed" "thu" "fri" "sat" "sun"))
    (type-opaque "T" (process-type
        (port "D" - (named-type "day"))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EnumFuncs" (exports "EnumFuncs")
    (reveal "T" (process
      (chp
        (seq (var-decl "d" (named-type "day")) (var-decl "r" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "D") (ident "d")) (assign (ident "r") (ord (ident "d"))) (assign (ident "r") (ord (first (named-type "day")))) (assign (ident "r") (ord (last (named-type "day")))) (sel
                (guard (ne (ident "d") (last (named-type "day")))
                  (assign (ident "d") (succ (ident "d"))))
                (guard (eq (ident "d") (last (named-type "day")))
                  (assign (ident "d") (first (named-type "day"))))) (send (ident "R") (ident "r"))))))))))
