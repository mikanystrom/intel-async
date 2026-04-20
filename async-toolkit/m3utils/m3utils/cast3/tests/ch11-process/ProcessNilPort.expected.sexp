(cast3-file
  (interface "ProcessNilPort"
    (type-opaque "T" (process-type
        (port "Trigger" - (nil-type))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcessNilPort" (exports "ProcessNilPort")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl-init "count" (nat-sugar-type (int-lit 8)) (int-lit 0)) (loop
          (seq (recv-discard (ident "Trigger")) (assign (ident "count") (add (ident "count") (int-lit 1))) (send (ident "R") (ident "count")))))))))))
