(cast3-file
  (interface "ProbeGuard"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProbeGuard" (exports "ProbeGuard")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (loop
          (sel
                (guard (bit-and (probe (ident "A")) (probe (ident "B")))
                  (seq (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (send (ident "R") (add (ident "a") (ident "b")))))
                (guard (bit-and (probe (ident "A")) (bit-not (probe (ident "B"))))
                  (seq (recv (ident "A") (ident "a")) (send (ident "R") (ident "a"))))
                (guard (bit-and (bit-not (probe (ident "A"))) (probe (ident "B")))
                  (seq (recv (ident "B") (ident "b")) (send (ident "R") (ident "b"))))))))))))
