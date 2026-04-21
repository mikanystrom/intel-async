(cast3-file
  (interface "ReplNondetSel"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "ReplNondetSel" (exports "ReplNondetSel")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "In") (ident "x")) (repl-det-sel "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1)))
                (guard (ne (ident "x") (ident "i"))
                  (send (ident "Out") (ident "i"))))))))))))
