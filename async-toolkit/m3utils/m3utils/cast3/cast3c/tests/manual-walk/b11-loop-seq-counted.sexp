(cast3-file
  (interface "B11LoopSeqCounted"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B11LoopSeqCounted" (exports "B11LoopSeqCounted")
    (reveal "T" (process
      (chp
        (elab-loop "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (send (ident "R") (ident "i"))))))))
