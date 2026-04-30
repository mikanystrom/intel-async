(cast3-file
  (interface "BlockNest"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "BlockNest" (exports "BlockNest")
    (reveal (ident "T") (process
      (chp
        (chp-proc-def "inc" (formals (formal "v" - (bits-type (int-lit 8)))) (bits-type (int-lit 8)) (assign (ident "inc") (add (ident "v") (int-lit 1))))
        (chp-proc-def "dbl" (formals (formal "v" - (bits-type (int-lit 8)))) (bits-type (int-lit 8)) (assign (ident "dbl") (add (ident "v") (ident "v"))))
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (sel
                (guard (lt (ident "x") (int-lit 128))
                  (chp-block (seq (var-decl "tmp" (bits-type (int-lit 8))) (seq (assign (ident "tmp") (call "dbl" (ident "x"))) (send (ident "R") (ident "tmp"))))))
                (guard (ge (ident "x") (int-lit 128))
                  (send (ident "R") (call "inc" (ident "x"))))))))))))))
