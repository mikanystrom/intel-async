(cast3-file
  (interface "RecvDiscard"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "RecvDiscard" (exports "RecvDiscard")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv-discard (ident "In")) (recv (ident "In") (ident "x")) (send (ident "Out") (ident "x"))))))))))
