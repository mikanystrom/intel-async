(cast3-file
  (interface "RecvDiscard"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "RecvDiscard" (exports "RecvDiscard")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (recv-discard (ident "L")) (send (ident "R") (int-lit 0)))))))))
