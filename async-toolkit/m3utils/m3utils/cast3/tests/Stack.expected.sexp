(cast3-file
  (interface "Stack"
    (type-opaque T (process-type
        (port Push - (integer #f #f 8 (0 255)))
        (port Pop + (integer #f #f 8 (0 255))))))
  (module "Stack" (exports "Stack")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id top) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id Push) (id top)) (send (id Pop) (id top)))))))))))
