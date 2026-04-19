(cast3-file
  (interface "E2eCounter"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "E2eCounter" (exports "E2eCounter")
    (reveal "T" (process
      (chp
        (seq (var-decl "i" (bits-type (int-lit 8))) (chp-block (seq (assign (ident "i") (int-lit 0)) (loop
          (seq (send (ident "R") (ident "i")) (assign (ident "i") (bit-and (add (ident "i") (int-lit 1)) (int-lit 255)))))))))))))
