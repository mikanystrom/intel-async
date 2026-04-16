(cast3-file
  (interface "OutProbe"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "OutProbe" (exports "OutProbe")
    (reveal "T" (process
      (chp
        (loop
          (sel
                (guard (probe (ident "R"))
                  (send (ident "R") (int-lit 42))))))))))
