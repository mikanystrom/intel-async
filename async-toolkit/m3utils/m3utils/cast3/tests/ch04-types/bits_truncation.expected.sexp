(cast3-file
  (interface "BitsTruncation"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitsTruncation" (exports "BitsTruncation")
    (reveal "T" (process
      (chp
        (seq (var-decl "b" (bits-type (int-lit 8))) (assign (ident "b") (int-lit 300)) (send (ident "R") (ident "b"))))))))
