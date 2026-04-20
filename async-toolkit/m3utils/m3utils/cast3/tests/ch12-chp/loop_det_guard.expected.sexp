(cast3-file
  (interface "LoopDetGuard"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "LoopDetGuard" (exports "LoopDetGuard")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "done" (bool-type)) (seq (assign (ident "done") (bool-lit #f)) (loop
          (det-sel
                (guard (eq (ident "done") (bool-lit #f))
                  (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (eq (ident "x") (int-lit 0))
                  (assign (ident "done") (bool-lit #t)))
                (else-guard
                  (send (ident "R") (ident "x"))))))))))))))))
