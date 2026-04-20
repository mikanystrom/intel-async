(cast3-file
  (interface "GhostContract"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "sent" (nat-unbounded))
    (ghost-var "recv_count" (nat-unbounded))
    (assume "valid_input" (ge (ident "sent") (int-lit 0)))
    (guarantee "output_count" (ge (ident "recv_count") (int-lit 0)))
    (invariant "flow" (ge (ident "sent") (ident "recv_count"))))
  (module "GhostContract" (exports "GhostContract")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (ghost-assign (ident "sent") (int-lit 0)) (ghost-assign (ident "recv_count") (int-lit 0)) (loop
          (seq (recv (ident "L") (ident "x")) (ghost-assign (ident "recv_count") (add (ident "recv_count") (int-lit 1))) (send (ident "R") (ident "x")) (ghost-assign (ident "sent") (add (ident "sent") (int-lit 1)))))))))))))
