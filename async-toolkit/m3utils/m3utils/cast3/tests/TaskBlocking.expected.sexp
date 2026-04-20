(cast3-file
  (interface "TaskBlocking"
    (type-opaque "T" (process-type
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "TaskBlocking" (exports "TaskBlocking")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (assign (ident "x") (int-lit 42)) (send (ident "Out") (ident "x"))))))))))
