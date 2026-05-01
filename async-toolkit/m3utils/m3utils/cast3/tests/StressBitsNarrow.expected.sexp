(cast3-file
  (interface "StressBitsNarrow"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 ())))))
  (module "StressBitsNarrow" (exports "StressBitsNarrow")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "wide" (integer #f #f 16 ())) (var-decl "narrow" (integer #f #f 8 ())) (seq (assign (id wide) 1000) (assign (id narrow) (id wide)) (send (id R) (id narrow))))))))))
