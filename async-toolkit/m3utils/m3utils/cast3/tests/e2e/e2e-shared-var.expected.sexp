(cast3-file
  (interface "Config"
    (type-opaque "T" (process-type
        (strap-port "cfg" - (nat-sugar-type (int-lit 8))))))
  (interface "Worker"
    (type-opaque "T" (process-type
        (strap-port "cfg" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "Config" (exports "Config")
    (reveal (ident "T") (process
      (chp
        (assign (ident "cfg") (int-lit 42))))))
  (module "Worker" (exports "Worker")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (assign (ident "x") (ident "cfg")) (assert (eq (ident "x") (int-lit 42)) (string-lit "shared var should be 42")) (print (ident "x")) (send (ident "R") (ident "x"))))))))))
