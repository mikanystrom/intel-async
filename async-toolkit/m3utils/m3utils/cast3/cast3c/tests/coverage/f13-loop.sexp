(cast3-file
  (interface "F13Loop"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F13Loop" (exports "F13Loop")
    (reveal "T" (process
      (chp
        (seq (var-decl "i" (bits-type (int-lit 8))) (assign (ident "i") (int-lit 0)) (loop
          (sel
                (guard (lt (ident "i") (int-lit 5))
                  (seq (send (ident "R") (ident "i")) (assign (ident "i") (add (ident "i") (int-lit 1)))))))))))))
