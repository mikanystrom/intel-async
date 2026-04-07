(cast3-file
  (interface "Counter"
    (type-opaque "T"
      (process-type
        (port "Count" + (nat-type (int-lit 0) (int-lit 99))))))
  (module "Counter" (exports "Counter")
    (reveal "T" (process
      (chp
        (seq
          (var-decl-init "n" (nat-type (int-lit 0) (int-lit 99)) (int-lit 0))
          (loop
            (seq
              (send (ident "Count") (ident "n"))
              (sel
                (guard (lt (ident "n") (int-lit 99))
                  (assign (ident "n") (add (ident "n") (int-lit 1))))
                (guard (eq (ident "n") (int-lit 99))
                  (assign (ident "n") (int-lit 0))))))))))))
