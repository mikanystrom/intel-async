(cast3-file
  (interface "SynthParSimple"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "SumOut" + (bits-type (int-lit 8)))
        (port "DiffOut" + (bits-type (int-lit 8))))))
  (module "SynthParSimple" (exports "SynthParSimple")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (var-decl "sum" (bits-type (int-lit 8))) (var-decl "diff" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (par (assign (ident "sum") (add (ident "a") (ident "b"))) (assign (ident "diff") (sub (ident "a") (ident "b")))) (send (ident "SumOut") (ident "sum")) (send (ident "DiffOut") (ident "diff")))))))))))
