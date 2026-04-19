(cast3-file
  (interface "B2iTrue"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B2iTrue" (exports "B2iTrue")
    (reveal "T" (process
      (chp
        (seq (send (ident "R") (call (ident "b2i") (bool-lit #t))) (send (ident "R") (call (ident "b2i") (bool-lit #f)))))))))
