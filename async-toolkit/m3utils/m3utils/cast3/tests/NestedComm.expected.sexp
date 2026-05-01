(cast3-file
  (interface "NestedComm"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "NestedComm" (exports "NestedComm")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (loop
          (seq (recv (id L) (id x)) (send (id R) (id x)))))))))))
