(cast3-file
  (interface "OpSendRecv"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "OpSendRecv" (exports "OpSendRecv")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (det-sel
                (guard (probe (ident "L"))
                  (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))))
