(cast3-file
  (interface "FSMDecode"
    (type-def "state" (enum-type "idle" "run" "halt"))
    (type-def "state_bits"
      (represents-type (named-type "state") (encoding-named "ord")))
    (type-opaque "T"
      (process-type
        (port "Raw" - (bits-type (int-lit 2)))
        (port "S" + (named-type "state"))
        (port "Valid" + (bool-type)))))
  (module "FSMDecode" (exports "FSMDecode")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "raw" (bits-type (int-lit 2)))
            (recv (ident "Raw") (ident "raw"))
            (sel
              (guard (le (ident "raw") (int-lit 2))
                (seq
                  (send (ident "S") (decode (ident "raw") (named-type "state")))
                  (send (ident "Valid") (bool-lit true))))
              (guard (gt (ident "raw") (int-lit 2))
                (send (ident "Valid") (bool-lit false)))))))))))
