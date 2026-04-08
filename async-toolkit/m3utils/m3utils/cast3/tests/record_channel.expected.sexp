(cast3-file
  (interface "PacketRouter"
    (type-def "header"
      (record-type
        (field "src" (nat-sugar-type (int-lit 8)))
        (field "dst" (nat-sugar-type (int-lit 8)))
        (field "data" (bits-type (int-lit 32)))))
    (type-opaque "T"
      (process-type
        (port "L" - (named-type "header"))
        (port "R" + (named-type "header"))
        (port "Drop" + (bool-type)))))
  (module "PacketRouter" (exports "PacketRouter")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "h" (named-type "header"))
            (recv (ident "L") (ident "h"))
            (sel
              (guard (ne (field-access (ident "h") "dst") (int-lit 0))
                (seq
                  (send (ident "R") (ident "h"))
                  (send (ident "Drop") (bool-lit false))))
              (guard (eq (field-access (ident "h") "dst") (int-lit 0))
                (send (ident "Drop") (bool-lit true)))))))))))
