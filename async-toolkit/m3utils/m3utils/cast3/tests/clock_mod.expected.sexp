(cast3-file
  (interface "Ring" (params (param-nat "M"))
    (type-def "T" (nat-type (int-lit 0) (sub (ident "M") (int-lit 1))))
    (func-def "add"
      (formals (formal "a" - (ident "T")) (formal "b" - (ident "T")))
      (ident "T")
      (assign (ident "add") (mod (add (ident "a") (ident "b")) (ident "M"))))
    (func-def "sub"
      (formals (formal "a" - (ident "T")) (formal "b" - (ident "T")))
      (ident "T")
      (assign (ident "sub") (mod (add (sub (ident "a") (ident "b")) (ident "M")) (ident "M")))))
  (derived-interface "Mod60" (instantiated-type (ident "Ring") (actuals (int-lit 60)))
)
  (derived-interface "Mod24" (instantiated-type (ident "Ring") (actuals (int-lit 24)))
)
  (interface "Clock"
    (type-opaque "T" (process-type
        (port "Seconds" + (nat-type (int-lit 0) (int-lit 59)))
        (port "Minutes" + (nat-type (int-lit 0) (int-lit 59)))
        (port "Hours" + (nat-type (int-lit 0) (int-lit 23))))))
  (module "Clock" (exports "Clock")
    (import (ident "Mod60"))
    (import (ident "Mod24"))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl-init "s" (field-access (ident "Mod60") "T") (int-lit 0)) (var-decl-init "m" (field-access (ident "Mod60") "T") (int-lit 0)) (var-decl-init "h" (field-access (ident "Mod24") "T") (int-lit 0)) (loop
=======
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "s" (field-access (ident "Mod60") "T")) (var-decl "m" (field-access (ident "Mod60") "T")) (var-decl "h" (field-access (ident "Mod24") "T")) (seq (assign (ident "s") (int-lit 0)) (assign (ident "m") (int-lit 0)) (assign (ident "h") (int-lit 0)) (loop
>>>>>>> origin/csp-decomposition
          (seq (par (send (ident "Seconds") (ident "s")) (send (ident "Minutes") (ident "m")) (send (ident "Hours") (ident "h"))) (assign (ident "s") (call-qualified "Mod60" "add" (ident "s") (int-lit 1))) (sel
                (guard (eq (ident "s") (int-lit 0))
                  (seq (assign (ident "m") (call-qualified "Mod60" "add" (ident "m") (int-lit 1))) (sel
                (guard (eq (ident "m") (int-lit 0))
                  (assign (ident "h") (call-qualified "Mod24" "add" (ident "h") (int-lit 1))))
                (guard (ne (ident "m") (int-lit 0))
                  (skip)))))
                (guard (ne (ident "s") (int-lit 0))
<<<<<<< HEAD
                  (skip))))))))))))
=======
                  (skip)))))))))))))
>>>>>>> origin/csp-decomposition
