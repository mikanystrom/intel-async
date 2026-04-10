(cast3-file
  (interface "OpsOrShort"
    (func-def "side_effect"
      (formals (formal "x" - (nat-unbounded)))
      (bool-type)
      (seq (print (ident "x")) (assign (ident "side_effect") (bool-lit true))))
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsOrShort" (exports "OpsOrShort")
    (reveal "T" (process
      (chp
        (seq (var-decl "r" (bool-type)) (assign (ident "r") (or (bool-lit true) (call "side_effect" (int-lit 42)))) (assert (eq (ident "r") (bool-lit true))) (var-decl "b" (bool-type)) (assign (ident "b") (bool-lit true)) (assign (ident "r") (or (ident "b") (call "side_effect" (int-lit 99)))) (assert (eq (ident "r") (bool-lit true))) (send (ident "R") (ident "r"))))))))
