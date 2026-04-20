(cast3-file
  (interface "SubrangeOps"
    (type-def "idx" (nat-type (int-lit 1) (int-lit 10)))
    (type-opaque "T" (process-type
        (port "L" - (ident "idx"))
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "SubrangeOps" (exports "SubrangeOps")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "i" (ident "idx")) (var-decl "n" (ident "idx")) (var-decl "p" (ident "idx")) (seq (recv (ident "L") (ident "i")) (sel
                (guard (lt (ident "i") (last (ident "idx")))
                  (assign (ident "n") (call "succ" (ident "i"))))
                (guard (eq (ident "i") (last (ident "idx")))
                  (assign (ident "n") (first (ident "idx"))))) (sel
                (guard (gt (ident "i") (first (ident "idx")))
                  (assign (ident "p") (call "pred" (ident "i"))))
                (guard (eq (ident "i") (first (ident "idx")))
                  (assign (ident "p") (last (ident "idx"))))) (send (ident "R") (add (call "ord" (ident "n")) (call "ord" (ident "p")))))))))))))
