(cast3-file
  (interface "StressBitRange"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "StressBitRange" (exports "StressBitRange")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (assign (ident "x") (int-lit 42)) (send (ident "R") (bit-range (ident "x") (int-lit 15) (int-lit 8)))))))))))
