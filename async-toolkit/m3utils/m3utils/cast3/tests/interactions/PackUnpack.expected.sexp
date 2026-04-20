(cast3-file
  (interface "PackUnpack"
    (type-def "header" (record-type
        (field "opcode" (bits-type (int-lit 6)))
        (field "rs" (bits-type (int-lit 5)))
        (field "rt" (bits-type (int-lit 5)))))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 16)))
        (port "R" + (bits-type (int-lit 16))))))
  (module "PackUnpack" (exports "PackUnpack")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "raw" (bits-type (int-lit 16))) (var-decl "h" (ident "header")) (loop
          (seq (recv (ident "L") (ident "raw")) (assign (ident "h") (unpack (ident "raw") (ident "header"))) (send (ident "R") (call "pack" (ident "h"))))))))))))
