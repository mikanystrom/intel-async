(cast3-file
  (interface "ArrayAccess"
    (type-opaque "T" (process-type
        (port "L" - (nat-type (int-lit 0) (int-lit 7)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ArrayAccess" (exports "ArrayAccess")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "table" (array-type (subrange-type (int-lit 0) (int-lit 7)) (nat-sugar-type (int-lit 8)))) (var-decl "idx" (nat-type (int-lit 0) (int-lit 7))) (seq (elab-loop "i" (range (int-lit 0) (sub (int-lit 8) (int-lit 1))) (assign (array-access (ident "table") (ident "i")) (mul (ident "i") (int-lit 10)))) (loop
          (seq (recv (ident "L") (ident "idx")) (send (ident "R") (array-access (ident "table") (ident "idx")))))))))))))
