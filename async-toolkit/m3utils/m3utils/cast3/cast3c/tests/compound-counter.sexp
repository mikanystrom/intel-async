(cast3-file
  (interface "CompoundCounter"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "CompoundCounter" (exports "CompoundCounter")
    (reveal "T" (process
      (chp
        (seq (var-decl "i" (nat-sugar-type (int-lit 8))) (assign (ident "i") (int-lit 0)) (loop
          (sel
                (guard (lt (ident "i") (int-lit 10))
                  (seq (send (ident "R") (ident "i")) (assign (ident "i") (add (ident "i") (int-lit 1)))))))))))))
