(cast3-file
  (interface "OpsAndShort"
    (ghost-var "call_count" (nat-unbounded))
    (func-def "side_effect"
      (formals (formal "x" - (nat-unbounded)))
      (bool-type)
      (seq (ghost-assign (ident "call_count") (add (ident "call_count") (int-lit 1))) (assign (ident "side_effect") (bool-lit true))))
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsAndShort" (exports "OpsAndShort")
    (reveal "T" (process
      (chp
        (seq (var-decl "r" (bool-type)) (ghost-assign (ident "call_count") (int-lit 0)) (assign (ident "r") (&& (bool-lit false) (call "side_effect" (int-lit 42)))) (assert (eq (ident "r") (bool-lit false))) (assert (eq (ident "call_count") (int-lit 0))) (assign (ident "r") (&& (bool-lit true) (call "side_effect" (int-lit 99)))) (assert (eq (ident "r") (bool-lit true))) (assert (eq (ident "call_count") (int-lit 1))) (send (ident "R") (ident "r"))))))))
