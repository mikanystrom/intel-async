(cast3-file
  (interface "RepresentsAll"
    (type-def "state" (enum-type "idle" "fetch" "exec" "wb"))
    (type-def "s_onehot" (represents-type (ident "state") (encoding-named "onehot")))
    (type-def "s_ord" (represents-type (ident "state") (encoding-named "ord")))
    (type-def "s_gray" (represents-type (ident "state") (encoding-named "gray")))
    (type-def "s_custom" (represents-type (ident "state") (encoding-explicit ("idle" 0) ("fetch" 1) ("exec" 3) ("wb" 7))))
    (type-opaque "T" (process-type
        (port "S" - (ident "state"))
        (port "R" + (bits-type (int-lit 8))))))
  (module "RepresentsAll" (exports "RepresentsAll")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "s" (ident "state")) (var-decl "oh" (ident "s_onehot")) (var-decl "o" (ident "s_ord")) (var-decl "g" (ident "s_gray")) (var-decl "c" (ident "s_custom")) (loop
          (seq (recv (ident "S") (ident "s")) (assign (ident "oh") (rep (ident "s") (ident "s_onehot"))) (assign (ident "o") (rep (ident "s") (ident "s_ord"))) (assign (ident "g") (rep (ident "s") (ident "s_gray"))) (assign (ident "c") (rep (ident "s") (ident "s_custom"))) (send (ident "R") (call "ord" (abstract (ident "oh")))))))))))))
