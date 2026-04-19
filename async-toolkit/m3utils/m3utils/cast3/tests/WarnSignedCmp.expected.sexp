(cast3-file
  (interface "WarnSignedCmp"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "WarnSignedCmp" (exports "WarnSignedCmp")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (sbits-type (int-lit 8))) (assign (ident "a") (int-lit 255)) (assign (ident "b") (int-lit 255)) (send (ident "R") (eq (ident "a") (ident "b")))))))))
