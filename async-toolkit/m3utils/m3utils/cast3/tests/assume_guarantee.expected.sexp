(cast3-file
  (interface "SaturatingAdder"
    (type-opaque "T"
      (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "S" + (nat-sugar-type (int-lit 8)))))
    (assume "A_valid" "values on A are in [0..200]")
    (assume "B_valid" "values on B are in [0..55]")
    (guarantee "no_overflow" "values on S are in [0..255]")
    (guarantee "correct" "S = min(A + B, 255)"))
  (module "SaturatingAdder" (exports "SaturatingAdder")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "a" (nat-sugar-type (int-lit 8)))
            (var-decl "b" (nat-sugar-type (int-lit 8)))
            (recv (ident "A") (ident "a"))
            (recv (ident "B") (ident "b"))
            (var-decl-init "sum" (int-unbounded) (add (ident "a") (ident "b")))
            (sel
              (guard (le (ident "sum") (int-lit 255))
                (send (ident "S") (ident "sum")))
              (guard (gt (ident "sum") (int-lit 255))
                (send (ident "S") (int-lit 255)))))))))))
