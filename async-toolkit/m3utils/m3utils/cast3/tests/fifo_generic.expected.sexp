(cast3-file
  (interface "ByteElem"
    (type-def "T" (nat-sugar-type (int-lit 8))))
  (interface "NibbleElem"
    (type-def "T" (nat-sugar-type (int-lit 4))))
  (generic-interface "FIFO2" (params (param-interface "Elem"))
    (type-opaque "T"
      (process-type
        (port "Enq" - (qualified-type "Elem" "T"))
        (port "Deq" + (qualified-type "Elem" "T"))
        (port "Full" + (bool-type))
        (port "Empty" + (bool-type)))))
  (generic-module "FIFO2"
    (params (param-nat "Depth") (param-interface "Elem"))
    (exports "FIFO2")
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
            (seq
              (par
                (send (ident "Full") (eq (ident "count") (ident "Depth")))
                (send (ident "Empty") (eq (ident "count") (int-lit 0))))
              (sel
                (guard (and (lt (ident "count") (ident "Depth")) (probe (ident "Enq")))
                  (seq
                    (recv (ident "Enq") (array-access (ident "buf") (ident "tail")))
                    (assign (ident "tail") (mod (add (ident "tail") (int-lit 1)) (ident "Depth")))
                    (assign (ident "count") (add (ident "count") (int-lit 1)))))
                (guard (and (gt (ident "count") (int-lit 0)) (probe (ident "Deq")))
                  (seq
                    (send (ident "Deq") (array-access (ident "buf") (ident "head")))
                    (assign (ident "head") (mod (add (ident "head") (int-lit 1)) (ident "Depth")))
                    (assign (ident "count") (sub (ident "count") (int-lit 1)))))))))))))
  (interface-inst "ByteFIFO" "FIFO2" (actuals (ident "ByteElem")))
  (interface-inst "NibbleFIFO" "FIFO2" (actuals (ident "NibbleElem"))))
