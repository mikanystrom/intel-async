(cast3-file
  (interface "RecvExprTest"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "RecvExprTest" (exports "RecvExprTest")
    (reveal "T" (process
      (chp
        (loop
          (send (ident "R") (recv-expression (ident "L")))))))))
