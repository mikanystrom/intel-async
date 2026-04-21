(cast3-file
  (interface "OpsAndShort"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsAndShort" (exports "OpsAndShort")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "r" (bool-type)) (seq (ghost-assign (ident "call_count") (int-lit 0)) (assign (ident "r") (&& (bool-lit #f) (call "side_effect" (int-lit 42)))) (assert (eq (ident "r") (bool-lit #f))) (assert (eq (ident "call_count") (int-lit 0))) (assign (ident "r") (&& (bool-lit #t) (call "side_effect" (int-lit 99)))) (assert (eq (ident "r") (bool-lit #t))) (assert (eq (ident "call_count") (int-lit 1))) (send (ident "R") (ident "r"))))))))))
