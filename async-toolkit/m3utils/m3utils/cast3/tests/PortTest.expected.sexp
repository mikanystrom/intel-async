(cast3-file
  (interface "PortTest"
    (type-opaque "T" (process-type
        (port "DataIn" - (bits-type (int-lit 8)))
        (port "DataOut" + (bits-type (int-lit 8)))
        (port "Status" + (bool-type))
        (port "Config" - (nat-type (int-lit 0) (int-lit 15))))))
  (module "PortTest" (exports "PortTest")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "cfg" (nat-type (int-lit 0) (int-lit 15))) (seq (recv (ident "Config") (ident "cfg")) (loop
          (seq (recv (ident "DataIn") (ident "x")) (send (ident "DataOut") (ident "x")) (send (ident "Status") (bool-lit #t))))))))))))
