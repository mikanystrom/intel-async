(cast3-file
  (interface "SharedWriteOnly"
    (type-opaque "T" (process-type
        (strap-port "status" - (nat-type (int-lit 0) (int-lit 3)))
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "SharedWriteOnly" (exports "SharedWriteOnly")
    (reveal (ident "T") (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (seq (assign (ident "status") (int-lit 1)) (loop
          (seq (recv (ident "L") (ident "x")) (assign (ident "status") (int-lit 2))))))))))))
