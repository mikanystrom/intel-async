(cast3-file
  (interface "Stack"
    (type-opaque "T" (process-type
        (port "Push" - (integer #f #f 8 (0 255)))
        (port "Pop" + (integer #f #f 8 (0 255))))))
  (module "Stack" (exports "Stack")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "top" (integer #f #f 8 (0 255))) (loop
          (seq (recv (id Push) (id top)) (send (id Pop) (id top)))))))))))
