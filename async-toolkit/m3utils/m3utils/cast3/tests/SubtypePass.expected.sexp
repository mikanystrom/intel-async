(cast3-file
  (interface "SubtypePass"
    (type-opaque "T" (process-type
        (port "L" - (nat-type (int-lit 0) (int-lit 99)))
        (port "R" + (nat-type (int-lit 0) (int-lit 255))))))
  (module "SubtypePass" (exports "SubtypePass")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-type (int-lit 0) (int-lit 99))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
