(cast3-file
  (interface "DecodeFunc"
    (type-def "op" (enum-type "nop" "add" "sub" "mul"))
    (type-opaque "T" (process-type
        (port "Raw" - (bits-type (int-lit 2)))
        (port "Op" + (ident "op")))))
  (module "DecodeFunc" (exports "DecodeFunc")
    (reveal (ident "T") (process
      (chp
<<<<<<< HEAD
        (seq (var-decl "raw" (bits-type (int-lit 2))) (var-decl "o" (named-type "op")) (loop
          (seq (recv (ident "Raw") (ident "raw")) (assign (ident "o") (decode (ident "raw") (ident "op"))) (send (ident "Op") (ident "o"))))))))))
=======
        (chp-block (seq (var-decl "raw" (bits-type (int-lit 2))) (var-decl "o" (ident "op")) (loop
          (seq (recv (ident "Raw") (ident "raw")) (assign (ident "o") (decode (ident "raw") (ident "op"))) (send (ident "Op") (ident "o")))))))))))
>>>>>>> origin/csp-decomposition
