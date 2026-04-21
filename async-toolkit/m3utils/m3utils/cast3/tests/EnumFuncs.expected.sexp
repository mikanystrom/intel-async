(cast3-file
  (interface "EnumFuncs"
    (type-def "day" (enum-type "mon" "tue" "wed" "thu" "fri" "sat" "sun"))
    (type-opaque "T" (process-type
        (port "D" - (ident "day"))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "EnumFuncs" (exports "EnumFuncs")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "d" (ident "day")) (var-decl "r" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "D") (ident "d")) (assign (ident "r") (call "ord" (ident "d"))) (assign (ident "r") (call "ord" (first (ident "day")))) (assign (ident "r") (call "ord" (last (ident "day")))) (sel
                (guard (ne (ident "d") (last (ident "day")))
                  (assign (ident "d") (call "succ" (ident "d"))))
                (guard (eq (ident "d") (last (ident "day")))
                  (assign (ident "d") (first (ident "day"))))) (send (ident "R") (ident "r")))))))))))
