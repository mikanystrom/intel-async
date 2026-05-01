(cast3-file
  (interface "Stack"
    (type-opaque "T" (process-type
        (port "Push" - (integer #f #f 8 (0 255)))
        (port "Pop" + (integer #f #f 8 (0 255))))))
  (module "Stack" (exports "Stack")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "top" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id Push) (id top)) (send (id Pop) (id top)))))))))))
