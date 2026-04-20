(cast3-file
  (interface "ByteElem"
    (type-def "T" (nat-sugar-type (int-lit 8))))
  (interface "NibbleElem"
    (type-def "T" (nat-sugar-type (int-lit 4))))
  (interface "FIFO2" (params (param-nat "Depth") (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (field-access (ident "Elem") "T"))
        (port "Deq" + (field-access (ident "Elem") "T"))
        (port "Full" + (bool-type))
        (port "Empty" + (bool-type)))))
  (module "FIFO2" (exports "FIFO2")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "buf" (array-type (int-lit 0) (sub (ident "Depth") (int-lit 1)) (field-access (ident "Elem") "T"))) (var-decl-init "head" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1))) (int-lit 0)) (var-decl-init "tail" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1))) (int-lit 0)) (var-decl-init "count" (nat-type (int-lit 0) (ident "Depth")) (int-lit 0)) (loop
=======
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "buf" (array-type (int-lit 0) (sub (ident "Depth") (int-lit 1)) (field-access (ident "Elem") "T"))) (var-decl "head" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1)))) (var-decl "tail" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1)))) (var-decl "count" (nat-type (int-lit 0) (ident "Depth"))) (seq (assign (ident "head") (int-lit 0)) (assign (ident "tail") (int-lit 0)) (assign (ident "count") (int-lit 0)) (loop
>>>>>>> origin/csp-decomposition
          (seq (par (send (ident "Full") (eq (ident "count") (ident "Depth"))) (send (ident "Empty") (eq (ident "count") (int-lit 0)))) (sel
                (guard (bit-and (lt (ident "count") (ident "Depth")) (probe (ident "Enq")))
                  (seq (recv (ident "Enq") (array-access (ident "buf") (ident "tail"))) (assign (ident "tail") (mod (add (ident "tail") (int-lit 1)) (ident "Depth"))) (assign (ident "count") (add (ident "count") (int-lit 1)))))
                (guard (bit-and (gt (ident "count") (int-lit 0)) (probe (ident "Deq")))
<<<<<<< HEAD
                  (seq (send (ident "Deq") (array-access (ident "buf") (ident "head"))) (assign (ident "head") (mod (add (ident "head") (int-lit 1)) (ident "Depth"))) (assign (ident "count") (sub (ident "count") (int-lit 1))))))))))))))
  (derived-interface "ByteFIFO" (instantiated-type (ident "FIFO2") (actuals (int-lit 4) (ident "ByteElem")))
)
  (derived-interface "NibbleFIFO" (instantiated-type (ident "FIFO2") (actuals (int-lit 4) (ident "NibbleElem")))
=======
                  (seq (send (ident "Deq") (array-access (ident "buf") (ident "head"))) (assign (ident "head") (mod (add (ident "head") (int-lit 1)) (ident "Depth"))) (assign (ident "count") (sub (ident "count") (int-lit 1)))))))))))))))
  (derived-interface "ByteFIFO" (instantiated-type (ident "FIFO2") (actuals (int-lit 4) (ident "ByteElem")))
)
  (derived-interface "NibbleFIFO" (instantiated-type (ident "FIFO2") (actuals (int-lit 8) (ident "NibbleElem")))
>>>>>>> origin/csp-decomposition
))
