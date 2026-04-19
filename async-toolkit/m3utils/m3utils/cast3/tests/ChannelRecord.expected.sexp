(cast3-file
  (interface "ChannelRecord"
    (type-def "packet" (record-type
        (field "src" (nat-sugar-type (int-lit 8)))
        (field "dst" (nat-sugar-type (int-lit 8)))
        (field "data" (bits-type (int-lit 32)))))
    (type-opaque "T" (process-type
        (port "In" - (named-type "packet"))
        (port "Out" + (named-type "packet")))))
  (module "ChannelRecord" (exports "ChannelRecord")
    (reveal "T" (process
      (chp
        (seq (var-decl "p" (named-type "packet")) (loop
          (seq (recv (ident "In") (ident "p")) (assign (field-access (ident "p") "src") (field-access (ident "p") "dst")) (assign (field-access (ident "p") "dst") (int-lit 0)) (send (ident "Out") (ident "p"))))))))))
