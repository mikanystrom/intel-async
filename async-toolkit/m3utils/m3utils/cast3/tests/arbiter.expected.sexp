(cast3-file
  (interface "Arbiter"
    (type-def "port_id" (enum-type "p0" "p1" "p2" "p3"))
    (type-opaque "T" (process-type
        (port "R0" - (bits-type (int-lit 8)))
        (port "R1" - (bits-type (int-lit 8)))
        (port "R2" - (bits-type (int-lit 8)))
        (port "R3" - (bits-type (int-lit 8)))
        (port "Grant" + (bits-type (int-lit 8)))
        (port "Winner" + (ident "port_id")))))
  (module "Arbiter" (exports "Arbiter")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (seq (ghost-var-decl-init "grant_count" (nat-unbounded) (int-lit 0)) (chp-block (seq (var-decl-init "priority" (ident "port_id") (ident "p0")) (var-decl "d" (bits-type (int-lit 8))) (loop
          (sel
                (guard (probe (bit-and (ident "R0") (eq (ident "priority") (ident "p0"))))
                  (seq (recv (ident "R0") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p0")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (call "succ" (ident "priority"))))
                (guard (eq (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (first (ident "port_id")))))))
                (guard (probe (bit-and (ident "R1") (eq (ident "priority") (ident "p1"))))
                  (seq (recv (ident "R1") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p1")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (call "succ" (ident "priority"))))
                (guard (eq (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (first (ident "port_id")))))))
                (guard (probe (bit-and (ident "R2") (eq (ident "priority") (ident "p2"))))
                  (seq (recv (ident "R2") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p2")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (call "succ" (ident "priority"))))
                (guard (eq (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (first (ident "port_id")))))))
                (guard (probe (bit-and (ident "R3") (eq (ident "priority") (ident "p3"))))
                  (seq (recv (ident "R3") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p3")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (call "succ" (ident "priority"))))
                (guard (eq (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (first (ident "port_id")))))))))))))))))
=======
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "priority" (ident "port_id")) (ghost-var-decl "grant_count" (nat-unbounded)) (seq (assign (ident "priority") (ident "p0")) (ghost-assign (ident "grant_count") (int-lit 0)) (loop
          (sel
                (guard (probe (bit-and (ident "R0") (eq (ident "priority") (ident "p0"))))
                  (chp-block (seq (var-decl "d" (bits-type (int-lit 8))) (seq (recv (ident "R0") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p0")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (call "succ" (ident "priority"))))
                (guard (eq (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (first (ident "port_id")))))))))
                (guard (probe (bit-and (ident "R1") (eq (ident "priority") (ident "p1"))))
                  (chp-block (seq (var-decl "d" (bits-type (int-lit 8))) (seq (recv (ident "R1") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p1")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (call "succ" (ident "priority"))))
                (guard (eq (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (first (ident "port_id")))))))))
                (guard (probe (bit-and (ident "R2") (eq (ident "priority") (ident "p2"))))
                  (chp-block (seq (var-decl "d" (bits-type (int-lit 8))) (seq (recv (ident "R2") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p2")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (call "succ" (ident "priority"))))
                (guard (eq (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (first (ident "port_id")))))))))
                (guard (probe (bit-and (ident "R3") (eq (ident "priority") (ident "p3"))))
                  (chp-block (seq (var-decl "d" (bits-type (int-lit 8))) (seq (recv (ident "R3") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p3")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (call "succ" (ident "priority"))))
                (guard (eq (ident "priority") (last (ident "port_id")))
                  (assign (ident "priority") (first (ident "port_id")))))))))))))))))))
>>>>>>> origin/csp-decomposition
