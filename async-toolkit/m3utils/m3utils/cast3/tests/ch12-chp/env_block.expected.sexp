(cast3-file
  (interface "EnvBlock"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "EnvBlock" (exports "EnvBlock")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (post-inc (ident "x")) (send (ident "R") (ident "x")))))))       (env (named-env "driver"       (chp
        (chp-block (seq (send (ident "R") (int-lit 42)) (recv-discard (ident "L")) (print (string-lit "done")))))))))))
