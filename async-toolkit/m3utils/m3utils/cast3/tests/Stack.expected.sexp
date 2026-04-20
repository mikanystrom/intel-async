(cast3-file
  (interface "Stack"
    (type-opaque "T" (process-type
        (port "Push" - (nat-sugar-type (int-lit 8)))
        (port "Pop" + (nat-sugar-type (int-lit 8))))))
  (module "Stack" (exports "Stack")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "top" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "Push") (ident "top")) (send (ident "Pop") (ident "top")))))))))))
