(cast3-file
  (interface "LangFeatures"
    (const-def "FDIV" (floored-div (int-lit 7) (int-lit 2)))
    (const-def "FMOD" (floored-mod (int-lit 7) (int-lit 2)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))
        (port "Interrupt" - (nil-type)))))
  (module "LangFeatures" (exports "LangFeatures")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (assign (ident "x") (peek (ident "L"))) (send (ident "R") (recv-expression (ident "L"))) (send (ident "R") (cond-expr (gt (ident "x") (int-lit 10)) (ident "x") (int-lit 0))) (send (ident "R") (call "b2i" (gt (ident "x") (int-lit 5)))))))))))))
