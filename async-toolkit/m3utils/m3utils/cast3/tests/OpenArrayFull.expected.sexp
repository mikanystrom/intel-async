(cast3-file
  (interface "OpenArrayFull"
    (func-def "sum_open"
      (formals (formal "a" - (open-array-type (nat-sugar-type (int-lit 32)))))
      (nat-sugar-type (int-lit 64))
      (seq (var-decl "s" (nat-sugar-type (int-lit 64))) (var-decl "i" (nat-sugar-type (int-lit 8))) (assign (ident "s") (int-lit 0)) (assign (ident "i") (int-lit 0)) (elab-par-loop "k" (range (int-lit 0) (sub (int-lit 5) (int-lit 1))) (seq (assign (ident "s") (add (ident "s") (array-access (ident "a") (ident "i")))) (assign (ident "i") (add (ident "i") (int-lit 1))))) (assign (ident "sum_open") (ident "s"))))
    (func-def "sum_open_2d"
      (formals (formal "a" - (open-array-type (array-type (int-lit 0) (int-lit 7) (nat-sugar-type (int-lit 16))))))
      (nat-sugar-type (int-lit 32))
      (seq (var-decl "s" (nat-sugar-type (int-lit 32))) (var-decl "i" (nat-sugar-type (int-lit 8))) (var-decl "j" (nat-sugar-type (int-lit 8))) (assign (ident "s") (int-lit 0)) (assign (ident "i") (int-lit 0)) (elab-par-loop "r" (range (int-lit 0) (sub (int-lit 3) (int-lit 1))) (seq (assign (ident "j") (int-lit 0)) (elab-par-loop "c" (range (int-lit 0) (sub (int-lit 8) (int-lit 1))) (seq (assign (ident "s") (add (ident "s") (array-access (array-access (ident "a") (ident "i")) (ident "j")))) (assign (ident "j") (add (ident "j") (int-lit 1))))) (assign (ident "i") (add (ident "i") (int-lit 1))))) (assign (ident "sum_open_2d") (ident "s"))))
    (func-def "max_open"
      (formals (formal "a" - (open-array-type (nat-sugar-type (int-lit 32)))))
      (nat-sugar-type (int-lit 32))
      (seq (var-decl "m" (nat-sugar-type (int-lit 32))) (var-decl "i" (nat-sugar-type (int-lit 8))) (assign (ident "m") (int-lit 0)) (assign (ident "i") (int-lit 0)) (elab-par-loop "k" (range (int-lit 0) (sub (int-lit 5) (int-lit 1))) (seq (det-sel
                (guard (gt (array-access (ident "a") (ident "i")) (ident "m"))
                  (assign (ident "m") (array-access (ident "a") (ident "i"))))
                (guard (le (array-access (ident "a") (ident "i")) (ident "m"))
                  (skip))) (assign (ident "i") (add (ident "i") (int-lit 1))))) (assign (ident "max_open") (ident "m"))))
    (type-opaque "T" (process-type
        (port "Total1D" + (nat-sugar-type (int-lit 64)))
        (port "Total2D" + (nat-sugar-type (int-lit 32)))
        (port "MaxVal" + (nat-sugar-type (int-lit 32))))))
  (module "OpenArrayFull" (exports "OpenArrayFull")
    (reveal "T" (process
      (chp
        (seq (var-decl "data1" (array-type (int-lit 0) (int-lit 4) (nat-sugar-type (int-lit 32)))) (assign (array-access (ident "data1") (int-lit 0)) (int-lit 10)) (assign (array-access (ident "data1") (int-lit 1)) (int-lit 20)) (assign (array-access (ident "data1") (int-lit 2)) (int-lit 30)) (assign (array-access (ident "data1") (int-lit 3)) (int-lit 40)) (assign (array-access (ident "data1") (int-lit 4)) (int-lit 50)) (var-decl "total" (nat-sugar-type (int-lit 64))) (assign (ident "total") (call "sum_open" (ident "data1"))) (send (ident "Total1D") (ident "total")) (var-decl "matrix" (array-type (int-lit 0) (int-lit 2) (array-type (int-lit 0) (int-lit 7) (nat-sugar-type (int-lit 16))))) (elab-loop "i" (range (int-lit 0) (sub (int-lit 3) (int-lit 1))) (elab-loop "j" (range (int-lit 0) (sub (int-lit 8) (int-lit 1))) (assign (array-access (array-access (ident "matrix") (ident "i")) (ident "j")) (add (mul (ident "i") (int-lit 8)) (ident "j"))))) (var-decl "total2d" (nat-sugar-type (int-lit 32))) (assign (ident "total2d") (call "sum_open_2d" (ident "matrix"))) (send (ident "Total2D") (ident "total2d")) (var-decl "mx" (nat-sugar-type (int-lit 32))) (assign (ident "mx") (call "max_open" (ident "data1"))) (send (ident "MaxVal") (ident "mx"))))))))
