(cast3-file
  (interface "Addr"
    (type-opaque "T" (nat-sugar-type (int-lit 64))))
  (interface "AddrSpec"
    (import "Addr")
    (type-opaque "T" (process-type
        (port "A" - (qualified-type "Addr" "T"))
        (port "R" + (qualified-type "Addr" "T")))))
  (module "Addr" (exports "Addr")
    (reveal "T" (nat-type (int-lit 0) (sub (exp (int-lit 2) (int-lit 48)) (int-lit 1)))))
  (module "AddrSpec" (exports "AddrSpec")
    (import "Addr")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (qualified-type "Addr" "T")) (loop
          (seq (recv (ident "A") (ident "a")) (send (ident "R") (ident "a"))))))))))
