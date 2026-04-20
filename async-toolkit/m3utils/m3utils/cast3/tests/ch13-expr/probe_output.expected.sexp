(cast3-file
  (interface "ProbeOutput"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "P" + (bits-type (int-lit 8)))
        (port "Q" + (bits-type (int-lit 8))))))
  (module "ProbeOutput" (exports "ProbeOutput")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (det-sel
                (guard (probe (ident "P"))
                  (send (ident "P") (ident "x")))
                (guard (probe (ident "Q"))
                  (send (ident "Q") (ident "x")))))))))))))
