(cast3-file
  (interface "ParallelCompose"
    (type-opaque "T" (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "C" - (nat-sugar-type (int-lit 8)))
        (port "X" + (nat-sugar-type (int-lit 8)))
        (port "Y" + (nat-sugar-type (int-lit 8))))))
  (module "ParallelCompose" (exports "ParallelCompose")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (var-decl "c" (nat-sugar-type (int-lit 8))) (loop
          (seq (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (recv (ident "C") (ident "c"))) (par (send (ident "X") (ident "a")) (send (ident "Y") (add (ident "b") (ident "c")))))))))))))
