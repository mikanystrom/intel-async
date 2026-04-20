(cast3-file
  (interface "StrapBadRT"
    (type-opaque "T" (process-type
        (strap-port "Pos" - (nat-type (int-lit 0) (int-lit 31)))
        (port "In" - (bits-type (int-lit 8)))
        (port "Out" + (bits-type (int-lit 8))))))
  (module "StrapBadRT" (exports "StrapBadRT")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "In") (ident "x")) (send (ident "Out") (add (ident "x") (ident "Pos"))))))))))))
