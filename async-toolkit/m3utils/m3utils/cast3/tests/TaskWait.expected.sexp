(cast3-file
  (interface "TaskWait"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "Out" + (bits-type (int-lit 8))))))
  (module "TaskWait" (exports "TaskWait")
    (reveal (ident "T") (process
      (chp
        (chp-block (loop
          (sel
                (guard (probe (ident "A"))
                  (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "A") (ident "x")) (send (ident "Out") (ident "x"))))))
                (guard (probe (ident "B"))
                  (chp-block (seq (var-decl "y" (bits-type (int-lit 8))) (seq (recv (ident "B") (ident "y")) (send (ident "Out") (ident "y"))))))))))))))
