(cast3-file
  (interface "RecvExprArith"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "RecvExprArith" (exports "RecvExprArith")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (loop
          (send (ident "R") (add (recv-expression (ident "A")) (recv-expression (ident "B")))))))))))
