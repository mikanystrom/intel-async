(cast3-file
  (interface "TypeOps"
    (type-def color (enum-type red green blue))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "TypeOps" (exports "TypeOps")
    (reveal (id T) (process
      (chp
        (sequence (send (id R) (apply (id ord) (first (id color)))) (send (id R) (apply (id ord) (last (id color)))) (send (id R) (apply (id ord) (apply (id succ) (first (id color))))) (send (id R) (apply (id ord) (apply (id pred) (last (id color)))))))))))
