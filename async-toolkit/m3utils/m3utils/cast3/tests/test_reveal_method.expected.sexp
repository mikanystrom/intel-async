(cast3-file
  (interface "Pipe"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 16)))
        (port "R" + (bits-type (int-lit 16)))
        (methods (proc-method "width" (formals) (nat-unbounded)) (task-method "flush" (formals) (unit-type))))))
  (module "Pipe" (exports "Pipe")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 16))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))       (reveal-proc-method "width" (assign (ident "width") (int-lit 16)))       (reveal-task-method "flush" (loop
          (sel
                (guard (probe (ident "L"))
                  (recv (ident "L") (ident "x")))
                (guard (bool-lit true)
                  (skip)))))))))
