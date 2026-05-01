(cast3-file
  (interface "Buffer"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "Buffer" (exports "Buffer")
    (reveal (id T) (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (seq (recv (id L) (id x)) (send (id R) (id x)))))))))))
