(cast3-file
  (interface "RepresentsAll"
    (type-def "state" (enum-type "idle" "fetch" "exec" "wb"))
    (type-def "s_onehot" (represents-type (ident "state") (encoding-named "onehot")))
    (type-def "s_ord" (represents-type (ident "state") (encoding-named "ord")))
    (type-def "s_gray" (represents-type (ident "state") (encoding-named "gray")))
    (type-def "s_custom" (represents-type (ident "state") (encoding-explicit ("state.idle" 0) ("state.fetch" 1) ("state.exec" 3) ("state.wb" 7))))
    (type-opaque "T" (process-type
        (port "S" - (ident "state"))
        (port "R" + (bits-type (int-lit 8))))))
  (module "RepresentsAll" (exports "RepresentsAll")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "s" (ident "state")) (var-decl "oh" (ident "s_onehot")) (var-decl "o" (ident "s_ord")) (var-decl "g" (ident "s_gray")) (var-decl "c" (ident "s_custom")) (var-decl "result" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "S") (ident "s")) (assign (ident "result") (int-lit 0)) (send (ident "R") (ident "result")))))))))))
