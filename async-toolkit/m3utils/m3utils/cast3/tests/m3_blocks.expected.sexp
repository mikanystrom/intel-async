(cast3-file
  (interface "Buffer"
    (type-def "T" (process-type
        (port "In" - (bits-type (int-lit 8)))
        (port "Out" + (bits-type (int-lit 8)))
        (methods (proc-method "is_idle" (formals) (bool-type)) (task-method "drain" (formals) (unit-type)) (proc-method "depth" (formals (formal "extra" - (nat-unbounded))) (nat-unbounded))))))
  (interface "FastBuffer"
    (type-def "T" (subtype-process (parent "Buffer" "T") (methods (method-override "drain" (skip)) (proc-method "new_helper" (formals) (nat-unbounded)) (task-method "reset" (formals) (unit-type))))))
  (module "Buffer" (exports "Buffer")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-proc-def "helper" (formals (formal "y" - (bits-type (int-lit 8)))) (bits-type (int-lit 8)) (assign (ident "helper") (ident "y"))) (chp-block (loop
          (seq (recv (ident "In") (ident "x")) (send (ident "Out") (call "helper" (ident "x"))))))))       (reveal-proc-method "is_idle" (assign (ident "is_idle") (bool-lit true)))       (reveal-task-method "drain" (skip))))))
