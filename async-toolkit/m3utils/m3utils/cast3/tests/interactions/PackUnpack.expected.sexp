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
    (reveal "T" (process
      (chp
        (seq (var-decl "raw" (bits-type (int-lit 16))) (var-decl "h" (named-type "header")) (chp-block (loop
          (seq (recv (ident "L") (ident "raw")) (assign (ident "h") (unpack (ident "raw") (named-type "header"))) (send (ident "R") (pack (ident "h"))))))))))))
