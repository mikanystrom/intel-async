(cast3-file
  (interface "ECCLib"
    (func-def "hamming_r"
      (formals (formal "n" - (nat-unbounded)))
      (nat-unbounded)
      (seq (var-decl-init "r" (nat-unbounded) (int-lit 1)) (sel
                (guard (gt (ident "n") (int-lit 2))
                  (assign (ident "r") (int-lit 2)))) (sel
                (guard (gt (ident "n") (int-lit 4))
                  (assign (ident "r") (int-lit 3)))) (sel
                (guard (gt (ident "n") (int-lit 11))
                  (assign (ident "r") (int-lit 4)))) (sel
                (guard (gt (ident "n") (int-lit 26))
                  (assign (ident "r") (int-lit 5)))) (sel
                (guard (gt (ident "n") (int-lit 57))
                  (assign (ident "r") (int-lit 6)))) (sel
                (guard (gt (ident "n") (int-lit 120))
                  (assign (ident "r") (int-lit 7)))) (assign (ident "hamming_r") (ident "r"))))
    (const-def "DATA_BITS" (int-lit 64))
    (const-def "CHECK_BITS" (call (ident "hamming_r") (ident "DATA_BITS")))
    (const-def "TOTAL_BITS" (add (ident "DATA_BITS") (ident "CHECK_BITS"))))
  (generic-interface "ECCEncoder" (params (param-nat "D") (param-nat "C"))
    (type-def "codeword" (record-type
        (field "data" (bits-type (ident "D")))
        (field "check" (bits-type (ident "C")))))
    (type-opaque "T" (process-type
        (port "DataIn" - (bits-type (ident "D")))
        (port "CodeOut" + (named-type "codeword")))))
  (generic-module "ECCEncoder" (params (param-nat "D") (param-nat "C")) (exports "ECCEncoder")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "din" (bits-type (ident "D"))) (recv (ident "DataIn") (ident "din")) (var-decl "cw" (named-type "codeword")) (assign (field-access (ident "cw") "data") (ident "din")) (assign (field-access (ident "cw") "check") (bit-xor (bit-range (ident "din") (sub (ident "C") (int-lit 1)) (int-lit 0)) (bit-range (ident "din") (sub (ident "D") (int-lit 1)) (sub (ident "D") (ident "C"))))) (send (ident "CodeOut") (ident "cw")))))))))
