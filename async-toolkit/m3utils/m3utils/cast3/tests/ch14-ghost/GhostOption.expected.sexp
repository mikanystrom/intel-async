(cast3-file
  (interface "GhostOption"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (ghost-var last_val (option-type (integer #f #f 8 (0 255)))))
  (module "GhostOption" (exports "GhostOption")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (ghost-assign (id last_val) (none)) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id last_val) (apply (id some) (id x))) (send (id R) (id x))))))))))))
