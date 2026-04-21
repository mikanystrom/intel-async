(cast3-file
  (interface "SharedDirections"
    (type-opaque "Config" (process-type
        (strap-port "rdonly" - (nat-type (int-lit 0) (int-lit 255)))
        (strap-port "wronly" + (nat-type (int-lit 0) (int-lit 3)))
        (strap-port "rdwr" +- (bits-type (int-lit 8))))))
  (module "SharedDirections" (exports "SharedDirections")
    (reveal (ident "Config") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (assign (ident "x") (ident "rdonly")) (assign (ident "wronly") (int-lit 1)) (assign (ident "rdwr") (add (ident "rdwr") (int-lit 1)))))))))))
