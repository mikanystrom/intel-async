(cast3-file
  (interface "PrecBitandRel"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PrecBitandRel" (exports "PrecBitandRel")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (bit-and (call "b2i" (gt (ident "x") (int-lit 5))) (call "b2i" (lt (ident "x") (int-lit 20)))))))))))))
