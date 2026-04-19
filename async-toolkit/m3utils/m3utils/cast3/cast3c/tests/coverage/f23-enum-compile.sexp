(cast3-file
  (interface "EnumCompile"
    (type-def "state" (enum-type "idle" "fetch" "exec" "wb"))
    (type-def "state_repr" (represents-type (named-type "state")
      (encoding-explicit ("idle" 0) ("fetch" 1) ("exec" 2) ("wb" 3))))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 2)))
        (port "R" + (bits-type (int-lit 2))))))
  (module "EnumCompile" (exports "EnumCompile")
    (reveal "T" (process
      (chp
        (seq
          (var-decl "s" (bits-type (int-lit 2)))
          (chp-block
            (loop
              (seq
                (recv (ident "L") (ident "s"))
                (send (ident "R") (add (ident "s") (int-lit 1))))))))))))
