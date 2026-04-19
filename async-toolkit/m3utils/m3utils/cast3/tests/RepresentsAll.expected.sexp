(cast3-file
  (interface "RepresentsAll"
    (type-def "state" (enum-type "idle" "fetch" "exec" "wb"))
    (type-def "s_onehot" (represents-type (named-type "state") (encoding-named "onehot")))
    (type-def "s_ord" (represents-type (named-type "state") (encoding-named "ord")))
    (type-def "s_gray" (represents-type (named-type "state") (encoding-named "gray")))
    (type-def "s_custom" (represents-type (named-type "state") (encoding-explicit ("idle" 0) ("fetch" 1) ("exec" 3) ("wb" 7))))
    (type-opaque "T" (process-type
        (port "S" - (named-type "state"))
        (port "R" + (bits-type (int-lit 8))))))
  (module "RepresentsAll" (exports "RepresentsAll")
    (reveal "T" (process
      (chp
        (seq (var-decl "s" (named-type "state")) (var-decl "oh" (named-type "s_onehot")) (var-decl "o" (named-type "s_ord")) (var-decl "g" (named-type "s_gray")) (var-decl "c" (named-type "s_custom")) (chp-block (loop
          (seq (recv (ident "S") (ident "s")) (assign (ident "oh") (rep (ident "s") (named-type "s_onehot"))) (assign (ident "o") (rep (ident "s") (named-type "s_ord"))) (assign (ident "g") (rep (ident "s") (named-type "s_gray"))) (assign (ident "c") (rep (ident "s") (named-type "s_custom"))) (send (ident "R") (ord (abstract (ident "oh")))))))))))))
