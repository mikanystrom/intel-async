(cast3-file
  (interface "Adder"
    (type-opaque "T"
      (process-type
        (port "A" - (nat-sugar-type (int-lit 32)))
        (port "B" - (nat-sugar-type (int-lit 32)))
        (port "S" + (nat-sugar-type (int-lit 32))))))
  (interface "AdderSpec"
    (ghost-var "total" (nat-unbounded))
    (invariant "total_correct" "total tracks the running sum of A inputs"))
  (module "Adder" (exports "Adder" "AdderSpec")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "a" (nat-sugar-type (int-lit 32)))
            (var-decl "b" (nat-sugar-type (int-lit 32)))
            (recv (ident "A") (ident "a"))
            (recv (ident "B") (ident "b"))
            (send (ident "S") (add (ident "a") (ident "b"))))))))))
