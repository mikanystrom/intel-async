(cast3-file
  (interface "PrecBitandRel"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PrecBitandRel" (exports "PrecBitandRel")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (send (ident "R") (bit-and (b2i (gt (ident "x") (int-lit 5))) (b2i (lt (ident "x") (int-lit 20)))))))))))))
