(cast3-file
  (interface "Base"
    (type-def "T" (process-type
        (port "X" - (bits-type (int-lit 8)))
        (port "Y" + (bits-type (int-lit 8)))
        (methods (proc-method "tag" (formals) (nat-unbounded)) (task-method "forward" (formals) (unit-type))))))
  (interface "Derived"
    (import "Base")
    (type-def "T" (subtype-process (parent "Base" "T") (methods (method-override "tag" (assign (ident "tag") (int-lit 99))) (method-override "forward" (skip)) (proc-method "extra" (formals) (bool-type))))))
  (module "Derived" (exports "Derived")
    (reveal "T" (process
      (chp
        (chp-block (seq (var-decl "v" (bits-type (int-lit 8))) (recv (ident "X") (ident "v")) (send (ident "Y") (ident "v")))))       (reveal-proc-method "extra" (assign (ident "extra") (bool-lit true)))))))
