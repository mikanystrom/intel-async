(cast3-file
  (interface "Producer"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "Producer" (exports "Producer")
    (reveal "T" (process
      (chp
        (seq (var-decl-init "i" (nat-sugar-type (int-lit 8)) (int-lit 0)) (loop
          (seq (send (ident "R") (ident "i")) (assign (ident "i") (add (ident "i") (int-lit 1))))))))))
  (interface "Consumer"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "Consumer" (exports "Consumer")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (print (ident "x")))))))))
