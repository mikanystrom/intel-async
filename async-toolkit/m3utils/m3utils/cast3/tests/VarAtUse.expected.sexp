(cast3-file
  (interface "VarAtUse"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 16)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "VarAtUse" (exports "VarAtUse")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (nat-sugar-type (int-lit 16))) (recv (ident "L") (ident "x")) (var-decl-init "lo" (nat-sugar-type (int-lit 8)) (mod (ident "x") (int-lit 256))) (var-decl-init "hi" (nat-sugar-type (int-lit 8)) (div (ident "x") (int-lit 256))) (sel
                (guard (gt (ident "hi") (int-lit 0))
                  (send (ident "R") (ident "hi")))
                (guard (eq (ident "hi") (int-lit 0))
                  (send (ident "R") (ident "lo")))))))))))
