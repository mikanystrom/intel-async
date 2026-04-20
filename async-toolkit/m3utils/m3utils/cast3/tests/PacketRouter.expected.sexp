(cast3-file
  (interface "PacketRouter"
    (type-def "header" (record-type
        (field "src" (nat-sugar-type (int-lit 8)))
        (field "dst" (nat-sugar-type (int-lit 8)))
        (field "data" (bits-type (int-lit 32)))))
    (type-opaque "T" (process-type
        (port "L" - (ident "header"))
        (port "R" + (ident "header"))
        (port "Drop" + (bool-type)))))
  (module "PacketRouter" (exports "PacketRouter")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "h" (ident "header")) (seq (recv (ident "L") (ident "h")) (sel
                (guard (ne (field-access (ident "h") "dst") (int-lit 0))
                  (seq (send (ident "R") (ident "h")) (send (ident "Drop") (bool-lit #f))))
                (guard (eq (field-access (ident "h") "dst") (int-lit 0))
                  (send (ident "Drop") (bool-lit #t)))))))))))))
