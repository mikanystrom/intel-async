(cast3-file
  (interface "ReplDetSel"
    (type-opaque "T" (process-type
        (port "In" - (integer #f #f 8 (0 255)))
        (port "Out" + (integer #f #f 8 (0 255))))))
  (module "ReplDetSel" (exports "ReplDetSel")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id In) (id x)) (repl-nondet-if "i" (range 0 (- 4 1))
                ((== (id x) (id i))
                  (send (id Out) (id i)))))))))))
