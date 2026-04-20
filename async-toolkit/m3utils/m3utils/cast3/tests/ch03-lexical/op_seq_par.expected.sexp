(cast3-file
  (interface "OpSeqPar"
    (type-opaque "T" (process-type
        (port "L1" - (nat-sugar-type (int-lit 8)))
        (port "L2" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "OpSeqPar" (exports "OpSeqPar")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (nat-sugar-type (int-lit 8))) (var-decl "b" (nat-sugar-type (int-lit 8))) (seq (par (recv (ident "L1") (ident "a")) (recv (ident "L2") (ident "b"))) (send (ident "R") (add (ident "a") (ident "b")))))))))))
