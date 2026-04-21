(cast3-file
  (interface "Readable"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "ReadWrite"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))
        (port "W" - (nat-sugar-type (int-lit 8))))))
  (module "ReadWrite" (exports "ReadWrite")
    (import (ident "Readable"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "W") (ident "x")) (send (ident "R") (ident "x")))))))))))
