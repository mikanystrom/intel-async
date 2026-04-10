(cast3-file
  (interface "Counter"
    (type-def "T" (process-type
        (port "Inc" - (bool-type))
        (port "Val" + (nat-sugar-type (int-lit 8)))
        (methods (proc-method "current_val" (formals) (nat-sugar-type (int-lit 8))) (proc-method "is_zero" (formals) (bool-type)) (task-method "reset" (formals) (unit-type))))))
  (module "Counter" (exports "Counter")
    (reveal "T" (process
      (chp
        (seq (var-decl-init "v" (nat-sugar-type (int-lit 8)) (int-lit 0)) (chp-block (seq (var-decl "b" (bool-type)) (loop
          (seq (recv (ident "Inc") (ident "b")) (assign (ident "v") (add (ident "v") (int-lit 1))) (send (ident "Val") (ident "v"))))))))       (reveal-proc-method "current_val" (assign (ident "current_val") (ident "v")))       (reveal-proc-method "is_zero" (sel
                (guard (eq (ident "v") (int-lit 0))
                  (assign (ident "is_zero") (bool-lit true)))
                (guard (ne (ident "v") (int-lit 0))
                  (assign (ident "is_zero") (bool-lit false)))))       (reveal-task-method "reset" (assign (ident "v") (int-lit 0)))))))
