(cast3-file
  (interface "RepresentsTest"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_enc" (represents-type (named-type "color")
      (encoding-explicit ("red" 0) ("green" 1) ("blue" 2))))
    (type-opaque "T" (process-type
        (port "In" - (bits-type (int-lit 2)))
        (port "Out" + (bits-type (int-lit 2))))))
  (module "RepresentsTest" (exports "RepresentsTest")
    (reveal "T" (process
      (chp
        (seq
          (var-decl "c" (bits-type (int-lit 2)))
          (chp-block
            (loop
              (seq
                (recv (ident "In") (ident "c"))
                (send (ident "Out") (ident "c")))))))))))
