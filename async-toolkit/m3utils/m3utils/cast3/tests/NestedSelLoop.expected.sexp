(cast3-file
  (interface "NestedSelLoop"
    (type-opaque "T" (process-type
        (port "Cmd" - (nat-sugar-type (int-lit 2)))
        (port "Data" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "NestedSelLoop" (exports "NestedSelLoop")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "cmd" (nat-sugar-type (int-lit 2))) (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "acc" (nat-sugar-type (int-lit 8))) (seq (assign (ident "acc") (int-lit 0)) (loop
          (seq (recv (ident "Cmd") (ident "cmd")) (sel
                (guard (eq (ident "cmd") (int-lit 0))
                  (seq (recv (ident "Data") (ident "x")) (assign (ident "acc") (add (ident "acc") (ident "x")))))
                (guard (eq (ident "cmd") (int-lit 1))
                  (loop
          (sel
                (guard (gt (ident "acc") (int-lit 0))
                  (seq (send (ident "R") (ident "acc")) (assign (ident "acc") (sub (ident "acc") (int-lit 1))))))))
                (guard (eq (ident "cmd") (int-lit 2))
                  (seq (send (ident "R") (ident "acc")) (assign (ident "acc") (int-lit 0))))
                (guard (eq (ident "cmd") (int-lit 3))
                  (skip)))))))))))))
