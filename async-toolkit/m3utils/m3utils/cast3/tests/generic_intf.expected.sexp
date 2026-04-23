(cast3-file
  (interface "WordData"
    (type-def "T" (bits-type (int-lit 32))))
  (generic-interface "FIFO" (params (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (field-access (ident "Elem") "T"))
        (port "Deq" + (field-access (ident "Elem") "T")))))
  (module "FIFO" (exports "FIFO")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "buf" (array-type (subrange-type (int-lit 0) (sub (ident "Depth") (int-lit 1))) (field-access (ident "Elem") "T"))) (var-decl "head" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1)))) (var-decl "tail" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1)))) (var-decl "count" (nat-type (int-lit 0) (ident "Depth"))) (seq (assign (ident "head") (int-lit 0)) (assign (ident "tail") (int-lit 0)) (assign (ident "count") (int-lit 0)) (loop
          (sel
                (guard (lt (ident "count") (ident "Depth"))
                  (seq (recv (ident "Enq") (array-access (ident "buf") (ident "tail"))) (assign (ident "tail") (mod (add (ident "tail") (int-lit 1)) (ident "Depth"))) (assign (ident "count") (add (ident "count") (int-lit 1)))))
                (guard (gt (ident "count") (int-lit 0))
                  (seq (send (ident "Deq") (array-access (ident "buf") (ident "head"))) (assign (ident "head") (mod (add (ident "head") (int-lit 1)) (ident "Depth"))) (assign (ident "count") (sub (ident "count") (int-lit 1))))))))))))))
  (interface-inst "WordFIFO" (instantiated-type (ident "FIFO") (actuals (ident "WordData")))
))
