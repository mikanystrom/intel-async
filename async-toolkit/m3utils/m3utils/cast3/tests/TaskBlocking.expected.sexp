(cast3-file
  (interface "TaskBlocking"
    (type-opaque "T" (process-type
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "TaskBlocking" (exports "TaskBlocking")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (seq (assign (ident "x") (int-lit 42)) (send (ident "Out") (ident "x"))))))       (reveal-task-method "good_task" (send (ident "Out") (int-lit 100)))))))
