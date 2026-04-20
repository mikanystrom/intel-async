(cast3-file
  (interface "PragmaGhostProc"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8)))))
    (ghost-var "ops" (nat-unbounded)))
  (module "PragmaGhostProc" (exports "PragmaGhostProc")
    (reveal "(ident "T")" (process
      (chp
        (seq (chp-proc-def "scale" (formals (formal "x" - (nat-unbounded))) (nat-unbounded) (assign (ident "scale") (mul (ident "x") (int-lit 2)))) (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (ghost-assign (ident "ops") (int-lit 0)) (loop
          (seq (recv (ident "L") (ident "v")) (ghost-assign (ident "ops") (add (ident "ops") (int-lit 1))) (pragma "max_cycles" ((int-lit 2))) (send (ident "R") (call "scale" (ident "v"))))))))))))))
