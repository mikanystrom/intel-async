(cast3-file
  (interface "NumberBuiltin"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "NumberBuiltin" (exports "NumberBuiltin")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 15)) (nat-sugar-type (int-lit 8)))) (send (ident "R") (number (ident "a"))))))))))
