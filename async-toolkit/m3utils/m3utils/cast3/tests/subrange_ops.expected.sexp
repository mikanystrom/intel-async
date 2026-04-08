(cast3-file
  (interface "SubrangeOps"
    (type-def "idx" (nat-type (int-lit 1) (int-lit 10)))
    (type-opaque "T"
      (process-type
        (port "L" - (named-type "idx"))
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "SubrangeOps" (exports "SubrangeOps")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "i" (named-type "idx"))
            (recv (ident "L") (ident "i"))
            (var-decl "n" (named-type "idx"))
            (sel
              (guard (lt (ident "i") (last (named-type "idx")))
                (assign (ident "n") (succ (ident "i"))))
              (guard (eq (ident "i") (last (named-type "idx")))
                (assign (ident "n") (first (named-type "idx")))))
            (var-decl "p" (named-type "idx"))
            (sel
              (guard (gt (ident "i") (first (named-type "idx")))
                (assign (ident "p") (pred (ident "i"))))
              (guard (eq (ident "i") (first (named-type "idx")))
                (assign (ident "p") (last (named-type "idx")))))
            (send (ident "R") (add (ord (ident "n")) (ord (ident "p")))))))))))
