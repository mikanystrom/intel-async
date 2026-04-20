(cast3-file
  (interface "ChannelRecord"
    (type-def "packet" (record-type
        (field "src" (nat-sugar-type (int-lit 8)))
        (field "dst" (nat-sugar-type (int-lit 8)))
        (field "data" (bits-type (int-lit 32)))))
    (type-opaque "T" (process-type
        (port "In" - (ident "packet"))
        (port "Out" + (ident "packet")))))
  (module "ChannelRecord" (exports "ChannelRecord")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "p" (ident "packet")) (loop
          (seq (recv (ident "In") (ident "p")) (assign (field-access (ident "p") "src") (field-access (ident "p") "dst")) (assign (field-access (ident "p") "dst") (int-lit 0)) (send (ident "Out") (ident "p")))))))))))
