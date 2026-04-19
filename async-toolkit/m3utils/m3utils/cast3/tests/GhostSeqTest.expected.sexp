(cast3-file
  (interface "GhostSeqTest"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "trace" (seq-type (nat-unbounded))))
  (module "GhostSeqTest" (exports "GhostSeqTest")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (ghost-var-decl "t" (seq-type (nat-unbounded))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "t") (call (ident "append") (ident "t") (ident "x"))) (send (ident "R") (ident "x")))))))))))
