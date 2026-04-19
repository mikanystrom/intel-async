(cast3-file
  (interface "TokenTypes"
    (type-def "token_a" (nat-sugar-type (int-lit 16))))
  (interface "WidgetTypes"
    (type-def "token_b" (nat-sugar-type (int-lit 16))))
  (interface "CrossBrand"
    (import "TokenTypes")
    (import "WidgetTypes")
    (type-opaque "T" (process-type
        (port "A" - (qualified-type "TokenTypes" "token_a"))
        (port "B" + (qualified-type "WidgetTypes" "token_b")))))
  (module "CrossBrand" (exports "CrossBrand")
    (import "TokenTypes")
    (import "WidgetTypes")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (qualified-type "TokenTypes" "token_a")) (loop
          (seq (recv (ident "A") (ident "a")) (send (ident "B") (ident "a"))))))))))
