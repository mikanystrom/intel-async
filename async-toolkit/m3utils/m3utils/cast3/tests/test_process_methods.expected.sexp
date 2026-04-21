(cast3-file
  (interface "Counter"
    (type-opaque "T" (process-type
        (port "Inc" - (bool-type))
        (port "Val" + (nat-sugar-type (int-lit 8))))))
  (module "Counter" (exports "Counter")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (var-decl "b" (bool-type)) (seq (assign (ident "v") (int-lit 0)) (loop
          (seq (recv (ident "Inc") (ident "b")) (assign (ident "v") (add (ident "v") (int-lit 1))) (send (ident "Val") (ident "v"))))))))))))
