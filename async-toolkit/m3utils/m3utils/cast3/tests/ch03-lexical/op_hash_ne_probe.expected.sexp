(cast3-file
  (interface "OpHashNeProbe"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (boolean #f)))))
  (module "OpHashNeProbe" (exports "OpHashNeProbe")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
                ((probe (id L))
                  (sequence (recv (id L) (id x)) (send (id R) (!= (id x) 0)))))))))))
