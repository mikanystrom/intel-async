(cast3-file
  (interface "GhostSeq"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (ghost-var trace (seq-type (integer #f #f () ()))))
  (module "GhostSeq" (exports "GhostSeq")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id trace) (apply (id append) (id trace) (id x))) (send (id R) (id x)))))))))))
