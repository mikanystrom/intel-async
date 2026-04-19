(cast3-file
  (interface "HammingTypes"
    (const-def "wordsize" (int-lit 32))
    (type-def "word" (bits-type (int-lit 32))))
  (interface "HammingLib"
    (import "HammingTypes")
    (func-external "hamming_weight"
      (formals (formal "n" - (qualified-type "HammingTypes" "word")))
      (nat-unbounded)
      (binding "m3" "HammingM3.Weight")))
  (interface "HammingProc"
    (import "HammingTypes")
    (type-opaque "T" (process-type
        (port "In" - (qualified-type "HammingTypes" "word"))
        (port "Out" + (nat-sugar-type (int-lit 6))))))
  (module "HammingProc" (exports "HammingProc")
    (import "HammingTypes")
    (import "HammingLib")
    (reveal "T" (process
      (process-type
        (port "In" - (qualified-type "HammingTypes" "word"))
        (port "Out" + (nat-sugar-type (int-lit 6))))
      (chp
        (seq (var-decl "x" (qualified-type "HammingTypes" "word"))
          (var-decl "w" (nat-sugar-type (int-lit 6)))
          (chp-block (loop
            (seq (recv (ident "In") (ident "x"))
              (assign (ident "w") (call-qualified "HammingLib" "hamming_weight" (ident "x")))
              (send (ident "Out") (ident "w")))))))))))
