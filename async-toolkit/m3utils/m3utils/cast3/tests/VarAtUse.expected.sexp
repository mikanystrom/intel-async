(cast3-file
  (interface "VarAtUse"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 16)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "VarAtUse" (exports "VarAtUse")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 16))) (var-decl "lo" (nat-sugar-type (int-lit 8))) (var-decl "hi" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "lo") (mod (ident "x") (int-lit 256))) (assign (ident "hi") (div (ident "x") (int-lit 256))) (sel
                (guard (gt (ident "hi") (int-lit 0))
                  (send (ident "R") (ident "hi")))
                (guard (eq (ident "hi") (int-lit 0))
                  (send (ident "R") (ident "lo")))))))))))))
