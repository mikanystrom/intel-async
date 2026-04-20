(cast3-file
  (interface "PrsBlock"
    (type-opaque "T" (process-type
        (port "A" - (bool-type))
        (port "B" - (bool-type))
        (port "Y" + (bool-type)))))
  (module "PrsBlock" (exports "PrsBlock")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (loop
          (seq (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (send (ident "Y") (bit-and (ident "a") (ident "b"))))))))       (prs "A & B -> Y+\n~A | ~B -> Y-")))))
