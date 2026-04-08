(cast3-file
  (interface "WordData"
    (type-def "T" (bits-type (int-lit 32))))
  (generic-interface "FIFO" (params (param-interface "Elem"))
    (type-opaque "T"
      (process-type
        (port "Enq" - (qualified-type "Elem" "T"))
        (port "Deq" + (qualified-type "Elem" "T")))))
  (generic-module "FIFO" (params (param-nat "Depth") (param-interface "Elem")) (exports "FIFO")
    (reveal "T" (process
      (chp
        (seq
          (var-decl "buf"
            (array-type (int-lit 0) (sub (ident "Depth") (int-lit 1))
              (qualified-type "Elem" "T")))
          (var-decl-init "head" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1))) (int-lit 0))
          (var-decl-init "tail" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1))) (int-lit 0))
          (var-decl-init "count" (nat-type (int-lit 0) (ident "Depth")) (int-lit 0))
          (loop
            (sel
              (guard (lt (ident "count") (ident "Depth"))
                (seq
                  (recv (ident "Enq") (array-access (ident "buf") (ident "tail")))
                  (assign (ident "tail") (mod (add (ident "tail") (int-lit 1)) (ident "Depth")))
                  (assign (ident "count") (add (ident "count") (int-lit 1)))))
              (guard (gt (ident "count") (int-lit 0))
                (seq
                  (send (ident "Deq") (array-access (ident "buf") (ident "head")))
                  (assign (ident "head") (mod (add (ident "head") (int-lit 1)) (ident "Depth")))
                  (assign (ident "count") (sub (ident "count") (int-lit 1))))))))))))
  (interface-inst "WordFIFO" "FIFO" (actuals (ident "WordData"))))
