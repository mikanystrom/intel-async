(cast3-file
  (interface "Arbiter"
    (type-def "port_id" (enum-type "p0" "p1" "p2" "p3"))
    (type-opaque "T" (process-type
        (port "R0" - (bits-type (int-lit 8)))
        (port "R1" - (bits-type (int-lit 8)))
        (port "R2" - (bits-type (int-lit 8)))
        (port "R3" - (bits-type (int-lit 8)))
        (port "Grant" + (bits-type (int-lit 8)))
        (port "Winner" + (named-type "port_id")))))
  (module "Arbiter" (exports "Arbiter")
    (reveal "T" (process
      (chp
        (seq (var-decl-init "priority" (named-type "port_id") (ident "p0")) (ghost-var-decl-init "grant_count" (nat-unbounded) (int-lit 0)) (loop
          (sel
                (guard (bit-and (probe (ident "R0")) (eq (ident "priority") (ident "p0")))
                  (seq (var-decl "d" (bits-type (int-lit 8))) (recv (ident "R0") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p0")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (named-type "port_id")))
                  (assign (ident "priority") (succ (ident "priority"))))
                (guard (eq (ident "priority") (last (named-type "port_id")))
                  (assign (ident "priority") (first (named-type "port_id")))))))
                (guard (bit-and (probe (ident "R1")) (eq (ident "priority") (ident "p1")))
                  (seq (var-decl "d" (bits-type (int-lit 8))) (recv (ident "R1") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p1")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (named-type "port_id")))
                  (assign (ident "priority") (succ (ident "priority"))))
                (guard (eq (ident "priority") (last (named-type "port_id")))
                  (assign (ident "priority") (first (named-type "port_id")))))))
                (guard (bit-and (probe (ident "R2")) (eq (ident "priority") (ident "p2")))
                  (seq (var-decl "d" (bits-type (int-lit 8))) (recv (ident "R2") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p2")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (named-type "port_id")))
                  (assign (ident "priority") (succ (ident "priority"))))
                (guard (eq (ident "priority") (last (named-type "port_id")))
                  (assign (ident "priority") (first (named-type "port_id")))))))
                (guard (bit-and (probe (ident "R3")) (eq (ident "priority") (ident "p3")))
                  (seq (var-decl "d" (bits-type (int-lit 8))) (recv (ident "R3") (ident "d")) (send (ident "Grant") (ident "d")) (send (ident "Winner") (ident "p3")) (ghost-assign (ident "grant_count") (add (ident "grant_count") (int-lit 1))) (sel
                (guard (ne (ident "priority") (last (named-type "port_id")))
                  (assign (ident "priority") (succ (ident "priority"))))
                (guard (eq (ident "priority") (last (named-type "port_id")))
                  (assign (ident "priority") (first (named-type "port_id")))))))))))))))
