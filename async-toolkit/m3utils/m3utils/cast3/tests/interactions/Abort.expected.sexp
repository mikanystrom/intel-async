(cast3-file
  (interface "Abort"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "Abort" (exports "Abort")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (sequence (recv (id L) (id x)) (if
                ((< (id x) 256)
                  (send (id R) (id x)))
                (else
                  (eval (apply (id abort)))))))))))))
