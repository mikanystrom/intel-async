(cast3-file
  (generic-interface "FPAddGeneric" (params (param-nat "E") (param-nat "M"))
    (type-opaque "T" (process-type
        (port "A" - (bits-type (add (add (int-lit 1) (ident "E")) (ident "M"))))
        (port "B" - (bits-type (add (add (int-lit 1) (ident "E")) (ident "M"))))
        (port "Mode" - (nat-type (int-lit 0) (int-lit 3)))
        (port "Result" + (bits-type (add (add (int-lit 1) (ident "E")) (ident "M"))))
        (port "Flags" + (bits-type (int-lit 4))))))
  (module "FPAddGeneric" (exports "FPAddGeneric")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (add (add (int-lit 1) (ident "E")) (ident "M")))) (var-decl "b" (bits-type (add (add (int-lit 1) (ident "E")) (ident "M")))) (var-decl "mode" (nat-type (int-lit 0) (int-lit 3))) (var-decl "result" (bits-type (add (add (int-lit 1) (ident "E")) (ident "M")))) (var-decl "flags" (bits-type (int-lit 4))) (var-decl-init "BIAS" (nat-unbounded) (sub (exp (int-lit 2) (sub (ident "E") (int-lit 1))) (int-lit 1))) (var-decl-init "EXP_MAX" (nat-unbounded) (sub (exp (int-lit 2) (ident "E")) (int-lit 1))) (var-decl-init "W" (nat-unbounded) (add (add (int-lit 1) (ident "E")) (ident "M"))) (var-decl-init "QNAN_BIT" (bits-type (add (add (int-lit 1) (ident "E")) (ident "M"))) (lshift (int-lit 1) (sub (ident "M") (int-lit 1)))) (var-decl-init "MANT_MASK" (bits-type (add (add (int-lit 1) (ident "E")) (ident "M"))) (sub (lshift (int-lit 1) (ident "M")) (int-lit 1))) (var-decl-init "EXP_MASK" (bits-type (add (add (int-lit 1) (ident "E")) (ident "M"))) (sub (lshift (int-lit 1) (ident "E")) (int-lit 1))) (loop
          (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (recv (ident "Mode") (ident "mode")) (chp-block (seq (var-decl-init "a_sign" (bits-type (int-lit 1)) (bit-range (ident "a") (add (ident "E") (ident "M")) (add (ident "E") (ident "M")))) (var-decl-init "a_exp" (nat-unbounded) (bit-range (ident "a") (sub (add (ident "E") (ident "M")) (int-lit 1)) (ident "M"))) (var-decl-init "a_mant" (bits-type (add (ident "M") (int-lit 5))) (bit-range (ident "a") (sub (ident "M") (int-lit 1)) (int-lit 0))) (var-decl-init "b_sign" (bits-type (int-lit 1)) (bit-range (ident "b") (add (ident "E") (ident "M")) (add (ident "E") (ident "M")))) (var-decl-init "b_exp" (nat-unbounded) (bit-range (ident "b") (sub (add (ident "E") (ident "M")) (int-lit 1)) (ident "M"))) (var-decl-init "b_mant" (bits-type (add (ident "M") (int-lit 5))) (bit-range (ident "b") (sub (ident "M") (int-lit 1)) (int-lit 0))) (seq (det-sel
                (guard (ne (ident "a_exp") (int-lit 0))
                  (assign (ident "a_mant") (bit-or (lshift (int-lit 1) (ident "M")) (ident "a_mant"))))
                (else-guard
                  (skip))) (det-sel
                (guard (ne (ident "b_exp") (int-lit 0))
                  (assign (ident "b_mant") (bit-or (lshift (int-lit 1) (ident "M")) (ident "b_mant"))))
                (else-guard
                  (skip))) (det-sel
                (guard (eq (ident "a_exp") (int-lit 0))
                  (assign (ident "a_exp") (int-lit 1)))
                (else-guard
                  (skip))) (det-sel
                (guard (eq (ident "b_exp") (int-lit 0))
                  (assign (ident "b_exp") (int-lit 1)))
                (else-guard
                  (skip))) (assign (ident "a_mant") (lshift (ident "a_mant") (int-lit 3))) (assign (ident "b_mant") (lshift (ident "b_mant") (int-lit 3))) (chp-block (seq (var-decl-init "a_is_nan" (bool-type) (bit-and (eq (bit-range (ident "a") (sub (add (ident "E") (ident "M")) (int-lit 1)) (ident "M")) (ident "EXP_MAX")) (ne (bit-range (ident "a") (sub (ident "M") (int-lit 1)) (int-lit 0)) (int-lit 0)))) (var-decl-init "b_is_nan" (bool-type) (bit-and (eq (bit-range (ident "b") (sub (add (ident "E") (ident "M")) (int-lit 1)) (ident "M")) (ident "EXP_MAX")) (ne (bit-range (ident "b") (sub (ident "M") (int-lit 1)) (int-lit 0)) (int-lit 0)))) (var-decl-init "a_is_inf" (bool-type) (bit-and (eq (bit-range (ident "a") (sub (add (ident "E") (ident "M")) (int-lit 1)) (ident "M")) (ident "EXP_MAX")) (eq (bit-range (ident "a") (sub (ident "M") (int-lit 1)) (int-lit 0)) (int-lit 0)))) (var-decl-init "b_is_inf" (bool-type) (bit-and (eq (bit-range (ident "b") (sub (add (ident "E") (ident "M")) (int-lit 1)) (ident "M")) (ident "EXP_MAX")) (eq (bit-range (ident "b") (sub (ident "M") (int-lit 1)) (int-lit 0)) (int-lit 0)))) (var-decl-init "a_is_zero" (bool-type) (eq (bit-range (ident "a") (sub (add (ident "E") (ident "M")) (int-lit 1)) (int-lit 0)) (int-lit 0))) (var-decl-init "b_is_zero" (bool-type) (eq (bit-range (ident "b") (sub (add (ident "E") (ident "M")) (int-lit 1)) (int-lit 0)) (int-lit 0))) (var-decl-init "is_special" (bool-type) (bool-lit #f)) (var-decl-init "CANON_NAN" (bits-type (add (add (int-lit 1) (ident "E")) (ident "M"))) (bit-or (lshift (ident "EXP_MAX") (ident "M")) (ident "QNAN_BIT"))) (var-decl-init "NEG_ZERO" (bits-type (add (add (int-lit 1) (ident "E")) (ident "M"))) (lshift (int-lit 1) (add (ident "E") (ident "M")))) (seq (assign (ident "flags") (int-lit 0)) (det-sel
                (guard (eq (ident "a_is_nan") (bool-lit #t))
                  (seq (assign (ident "result") (bit-or (ident "a") (ident "QNAN_BIT"))) (assign (ident "is_special") (bool-lit #t))))
                (guard (eq (ident "b_is_nan") (bool-lit #t))
                  (seq (assign (ident "result") (bit-or (ident "b") (ident "QNAN_BIT"))) (assign (ident "is_special") (bool-lit #t))))
                (guard (bit-and (eq (ident "a_is_inf") (bool-lit #t)) (eq (ident "b_is_inf") (bool-lit #t)))
                  (det-sel
                (guard (eq (ident "a_sign") (ident "b_sign"))
                  (seq (assign (ident "result") (ident "a")) (assign (ident "is_special") (bool-lit #t))))
                (else-guard
                  (seq (assign (ident "result") (ident "CANON_NAN")) (assign (ident "flags") (bit-or (ident "flags") (int-lit 8))) (assign (ident "is_special") (bool-lit #t))))))
                (guard (eq (ident "a_is_inf") (bool-lit #t))
                  (seq (assign (ident "result") (ident "a")) (assign (ident "is_special") (bool-lit #t))))
                (guard (eq (ident "b_is_inf") (bool-lit #t))
                  (seq (assign (ident "result") (ident "b")) (assign (ident "is_special") (bool-lit #t))))
                (guard (bit-and (eq (ident "a_is_zero") (bool-lit #t)) (eq (ident "b_is_zero") (bool-lit #t)))
                  (seq (det-sel
                (guard (bit-and (eq (ident "a_sign") (int-lit 1)) (eq (ident "b_sign") (int-lit 1)))
                  (assign (ident "result") (ident "NEG_ZERO")))
                (else-guard
                  (det-sel
                (guard (eq (ident "mode") (int-lit 2))
                  (assign (ident "result") (ident "NEG_ZERO")))
                (else-guard
                  (assign (ident "result") (int-lit 0)))))) (assign (ident "is_special") (bool-lit #t))))
                (guard (eq (ident "a_is_zero") (bool-lit #t))
                  (seq (assign (ident "result") (ident "b")) (assign (ident "is_special") (bool-lit #t))))
                (guard (eq (ident "b_is_zero") (bool-lit #t))
                  (seq (assign (ident "result") (ident "a")) (assign (ident "is_special") (bool-lit #t))))
                (else-guard
                  (skip))) (det-sel
                (guard (eq (ident "is_special") (bool-lit #f))
                  (chp-block (seq (var-decl-init "swapped" (bool-type) (bool-lit #f)) (seq (det-sel
                (guard (lt (ident "a_exp") (ident "b_exp"))
                  (chp-block (seq (var-decl-init "tmp_sign" (bits-type (int-lit 1)) (ident "a_sign")) (var-decl-init "tmp_exp" (nat-unbounded) (ident "a_exp")) (var-decl-init "tmp_mant" (bits-type (add (ident "M") (int-lit 5))) (ident "a_mant")) (seq (assign (ident "a_sign") (ident "b_sign")) (assign (ident "a_exp") (ident "b_exp")) (assign (ident "a_mant") (ident "b_mant")) (assign (ident "b_sign") (ident "tmp_sign")) (assign (ident "b_exp") (ident "tmp_exp")) (assign (ident "b_mant") (ident "tmp_mant")) (assign (ident "swapped") (bool-lit #t))))))
                (else-guard
                  (skip))) (chp-block (seq (var-decl-init "exp_diff" (nat-unbounded) (sub (ident "a_exp") (ident "b_exp"))) (var-decl-init "sticky" (bits-type (int-lit 1)) (int-lit 0)) (seq (det-sel
                (guard (gt (ident "exp_diff") (add (ident "M") (int-lit 3)))
                  (seq (assign (ident "sticky") (ne (ident "b_mant") (int-lit 0))) (assign (ident "b_mant") (int-lit 0))))
                (guard (gt (ident "exp_diff") (int-lit 0))
                  (chp-block (seq (var-decl-init "shifted_out" (bits-type (add (ident "M") (int-lit 5))) (bit-and (ident "b_mant") (sub (lshift (int-lit 1) (ident "exp_diff")) (int-lit 1)))) (seq (assign (ident "sticky") (ne (ident "shifted_out") (int-lit 0))) (assign (ident "b_mant") (rshift (ident "b_mant") (ident "exp_diff")))))))
                (else-guard
                  (skip))) (chp-block (seq (var-decl-init "r_sign" (bits-type (int-lit 1)) (ident "a_sign")) (var-decl-init "r_exp" (nat-unbounded) (ident "a_exp")) (var-decl "r_mant" (bits-type (add (ident "M") (int-lit 5)))) (seq (det-sel
                (guard (eq (ident "a_sign") (ident "b_sign"))
                  (assign (ident "r_mant") (add (ident "a_mant") (ident "b_mant"))))
                (else-guard
                  (det-sel
                (guard (ge (ident "a_mant") (ident "b_mant"))
                  (assign (ident "r_mant") (sub (ident "a_mant") (ident "b_mant"))))
                (else-guard
                  (seq (assign (ident "r_mant") (sub (ident "b_mant") (ident "a_mant"))) (assign (ident "r_sign") (ident "b_sign"))))))) (det-sel
                (guard (eq (ident "r_mant") (int-lit 0))
                  (seq (assign (ident "r_exp") (int-lit 0)) (det-sel
                (guard (eq (ident "mode") (int-lit 2))
                  (assign (ident "r_sign") (int-lit 1)))
                (else-guard
                  (assign (ident "r_sign") (int-lit 0))))))
                (guard (eq (bit-range (ident "r_mant") (add (ident "M") (int-lit 4)) (add (ident "M") (int-lit 4))) (int-lit 1))
                  (seq (assign (ident "sticky") (bit-or (ident "sticky") (bit-range (ident "r_mant") (int-lit 0) (int-lit 0)))) (assign (ident "r_mant") (rshift (ident "r_mant") (int-lit 1))) (assign (ident "r_exp") (add (ident "r_exp") (int-lit 1)))))
                (else-guard
                  (skip))) (chp-block (seq (var-decl-init "guard" (bits-type (int-lit 1)) (bit-range (ident "r_mant") (int-lit 2) (int-lit 2))) (var-decl-init "round_bit" (bits-type (int-lit 1)) (bit-range (ident "r_mant") (int-lit 1) (int-lit 1))) (var-decl-init "round_up" (bool-type) (bool-lit #f)) (seq (assign (ident "sticky") (bit-or (ident "sticky") (bit-range (ident "r_mant") (int-lit 0) (int-lit 0)))) (det-sel
                (guard (eq (ident "mode") (int-lit 0))
                  (assign (ident "round_up") (bit-and (eq (ident "guard") (int-lit 1)) (bit-or (bit-or (eq (ident "round_bit") (int-lit 1)) (eq (ident "sticky") (int-lit 1))) (eq (bit-range (ident "r_mant") (int-lit 3) (int-lit 3)) (int-lit 1))))))
                (guard (eq (ident "mode") (int-lit 1))
                  (assign (ident "round_up") (bool-lit #f)))
                (guard (eq (ident "mode") (int-lit 2))
                  (assign (ident "round_up") (bit-and (eq (ident "r_sign") (int-lit 1)) (bit-or (bit-or (eq (ident "guard") (int-lit 1)) (eq (ident "round_bit") (int-lit 1))) (eq (ident "sticky") (int-lit 1))))))
                (guard (eq (ident "mode") (int-lit 3))
                  (assign (ident "round_up") (bit-and (eq (ident "r_sign") (int-lit 0)) (bit-or (bit-or (eq (ident "guard") (int-lit 1)) (eq (ident "round_bit") (int-lit 1))) (eq (ident "sticky") (int-lit 1))))))
                (else-guard
                  (assign (ident "round_up") (bool-lit #f)))) (assign (ident "r_mant") (rshift (ident "r_mant") (int-lit 3))) (det-sel
                (guard (eq (ident "round_up") (bool-lit #t))
                  (seq (assign (ident "r_mant") (add (ident "r_mant") (int-lit 1))) (det-sel
                (guard (eq (bit-range (ident "r_mant") (add (ident "M") (int-lit 1)) (add (ident "M") (int-lit 1))) (int-lit 1))
                  (seq (assign (ident "r_mant") (rshift (ident "r_mant") (int-lit 1))) (assign (ident "r_exp") (add (ident "r_exp") (int-lit 1)))))
                (else-guard
                  (skip)))))
                (else-guard
                  (skip))) (det-sel
                (guard (bit-or (bit-or (eq (ident "guard") (int-lit 1)) (eq (ident "round_bit") (int-lit 1))) (eq (ident "sticky") (int-lit 1)))
                  (assign (ident "flags") (bit-or (ident "flags") (int-lit 1))))
                (else-guard
                  (skip))) (det-sel
                (guard (ge (ident "r_exp") (ident "EXP_MAX"))
                  (seq (assign (ident "result") (bit-or (lshift (ident "r_sign") (add (ident "E") (ident "M"))) (lshift (ident "EXP_MAX") (ident "M")))) (assign (ident "flags") (bit-or (bit-or (ident "flags") (int-lit 4)) (int-lit 1)))))
                (guard (bit-and (eq (ident "r_exp") (int-lit 0)) (ne (ident "r_mant") (int-lit 0)))
                  (seq (assign (ident "result") (bit-or (lshift (ident "r_sign") (add (ident "E") (ident "M"))) (bit-and (ident "r_mant") (ident "MANT_MASK")))) (assign (ident "flags") (bit-or (ident "flags") (int-lit 2)))))
                (else-guard
                  (assign (ident "result") (bit-or (bit-or (lshift (ident "r_sign") (add (ident "E") (ident "M"))) (lshift (bit-and (ident "r_exp") (ident "EXP_MASK")) (ident "M"))) (bit-and (ident "r_mant") (ident "MANT_MASK")))))))))))))))))))
                (else-guard
                  (skip))) (send (ident "Result") (ident "result")) (send (ident "Flags") (ident "flags")))))))))))))))))
