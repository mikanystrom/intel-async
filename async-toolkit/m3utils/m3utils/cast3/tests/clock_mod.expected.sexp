(cast3-file
  (generic-interface "Ring" (params (param-nat "M"))
    (type-def "T" (nat-type (int-lit 0) (sub (ident "M") (int-lit 1))))
    (func-def "add"
      (formals (formal "a" - (named-type "T")) (formal "b" - (named-type "T")))
      (named-type "T")
      (assign (ident "add") (mod (add (ident "a") (ident "b")) (ident "M"))))
    (func-def "sub"
      (formals (formal "a" - (named-type "T")) (formal "b" - (named-type "T")))
      (named-type "T")
      (assign (ident "sub") (mod (add (sub (ident "a") (ident "b")) (ident "M")) (ident "M")))))
  (interface-inst "Mod60" "Ring" (actuals (int-lit 60)))
  (interface-inst "Mod24" "Ring" (actuals (int-lit 24)))
  (interface "Clock"
    (type-opaque "T"
      (process-type
        (port "Seconds" + (nat-type (int-lit 0) (int-lit 59)))
        (port "Minutes" + (nat-type (int-lit 0) (int-lit 59)))
        (port "Hours" + (nat-type (int-lit 0) (int-lit 23))))))
  (module "Clock" (exports "Clock")
    (import "Mod60")
    (import "Mod24")
    (reveal "T" (process
      (chp
        (seq
          (var-decl-init "s" (qualified-type "Mod60" "T") (int-lit 0))
          (var-decl-init "m" (qualified-type "Mod60" "T") (int-lit 0))
          (var-decl-init "h" (qualified-type "Mod24" "T") (int-lit 0))
          (loop
            (seq
              (par
                (send (ident "Seconds") (ident "s"))
                (send (ident "Minutes") (ident "m"))
                (send (ident "Hours") (ident "h")))
              (assign (ident "s") (call-qualified "Mod60" "add" (ident "s") (int-lit 1)))
              (sel
                (guard (eq (ident "s") (int-lit 0))
                  (seq
                    (assign (ident "m") (call-qualified "Mod60" "add" (ident "m") (int-lit 1)))
                    (sel
                      (guard (eq (ident "m") (int-lit 0))
                        (assign (ident "h") (call-qualified "Mod24" "add" (ident "h") (int-lit 1))))
                      (guard (ne (ident "m") (int-lit 0))
                        (skip)))))
                (guard (ne (ident "s") (int-lit 0))
                  (skip)))))))))))
