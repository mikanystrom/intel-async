(cast3-file
  (interface "OpsAndShort"
    (func-def "side_effect"
      (formals (formal "x" - (nat-unbounded)))
      (bool-type)
      (seq (print (ident "x")) (assign (ident "side_effect") (bool-lit true))))
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsAndShort" (exports "OpsAndShort")
    (reveal "T" (process
      (chp
        (seq (var-decl "r" (bool-type)) (assign (ident "r") (and (bool-lit false) (call "side_effect" (int-lit 42)))) (assert (eq (ident "r") (bool-lit false))) (var-decl "b" (bool-type)) (assign (ident "b") (bool-lit false)) (assign (ident "r") (and (ident "b") (call "side_effect" (int-lit 99)))) (assert (eq (ident "r") (bool-lit false))) (send (ident "R") (ident "r"))))))))
