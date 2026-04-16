(cast3-file
  (interface "F16Ghost"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F16Ghost" (exports "F16Ghost")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (ghost-var-decl "total" (nat-unbounded)) (assign (ident "x") (int-lit 7)) (ghost-assign (ident "total") (add (ident "total") (ident "x"))) (send (ident "R") (ident "x"))))))))
