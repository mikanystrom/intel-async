(cast3-file
  (interface "PrecRelShift"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PrecRelShift" (exports "PrecRelShift")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "b2i" (gt (lshift (ident "x") (int-lit 1)) (int-lit 10))))))))))))
