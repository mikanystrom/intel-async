(cast3-file
  (interface "SatAdd"
    (type-opaque "T"
      (process-type
        (port "A" - (nat-sugar-type (int-lit 8)))
        (port "B" - (nat-sugar-type (int-lit 8)))
        (port "S" + (nat-sugar-type (int-lit 8)))))
    (assume "inputs_bounded" "A + B never exceeds 510")
    (guarantee "output_valid" "S = min(A + B, 255)"))
  (module "SatAdd" (exports "SatAdd")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "a" (nat-sugar-type (int-lit 8)))
            (var-decl "b" (nat-sugar-type (int-lit 8)))
            (recv (ident "A") (ident "a"))
            (recv (ident "B") (ident "b"))
            (var-decl-init "sum" (int-unbounded) (add (ident "a") (ident "b")))
            (sel
              (guard (le (ident "sum") (int-lit 255))
                (send (ident "S") (val (ident "sum") (nat-sugar-type (int-lit 8)))))
              (guard (gt (ident "sum") (int-lit 255))
                (send (ident "S") (int-lit 255)))))))))))
