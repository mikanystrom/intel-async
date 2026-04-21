(cast3-file
  (interface "FSMDecode"
    (type-def "state" (enum-type "idle" "run" "halt"))
    (type-def "state_bits" (represents-type (ident "state") (encoding-named "ord")))
    (type-opaque "T" (process-type
        (port "Raw" - (bits-type (int-lit 2)))
        (port "S" + (ident "state"))
        (port "Valid" + (bool-type)))))
  (module "FSMDecode" (exports "FSMDecode")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "raw" (bits-type (int-lit 2))) (seq (recv (ident "Raw") (ident "raw")) (sel
                (guard (le (ident "raw") (int-lit 2))
                  (seq (send (ident "S") (decode (ident "raw") (ident "state"))) (send (ident "Valid") (bool-lit #t))))
                (guard (gt (ident "raw") (int-lit 2))
                  (send (ident "Valid") (bool-lit #f)))))))))))))
