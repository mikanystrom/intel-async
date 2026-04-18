(cast3-file
  (interface "SharedReadOnly"
    (type-opaque "T" (process-type
        (strap-port "cfg" - (nat-type (int-lit 0) (int-lit 31)))
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SharedReadOnly" (exports "SharedReadOnly")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (add (ident "x") (ident "cfg"))))))))))))
