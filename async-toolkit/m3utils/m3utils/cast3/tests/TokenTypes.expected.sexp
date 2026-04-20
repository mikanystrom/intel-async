(cast3-file
  (interface "TokenTypes"
    (type-def "token_a" (nat-sugar-type (int-lit 16))))
  (interface "WidgetTypes"
    (type-def "token_b" (nat-sugar-type (int-lit 16))))
  (interface "CrossBrand"
    (import (ident "TokenTypes"))
    (import (ident "WidgetTypes"))
    (type-opaque "T" (process-type
        (port "A" - (field-access (ident "TokenTypes") "token_a"))
        (port "B" + (field-access (ident "WidgetTypes") "token_b")))))
  (module "CrossBrand" (exports "CrossBrand")
    (import (ident "TokenTypes"))
    (import (ident "WidgetTypes"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (field-access (ident "TokenTypes") "token_a")) (loop
          (seq (recv (ident "A") (ident "a")) (send (ident "B") (ident "a")))))))))))
