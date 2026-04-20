(cast3-file
  (interface "PragmaOneArg"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "PragmaOneArg" (exports "PragmaOneArg")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (pragma "insert_skid" ((ident "L"))) (send (ident "R") (ident "x")))))))))))
