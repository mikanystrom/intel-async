(cast3-file
  (interface "GhostContract"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (ghost-var sent (integer #f #f () ()))
    (ghost-var recv_count (integer #f #f () ()))
    (assume valid_input (>= (id sent) 0))
    (guarantee output_count (>= (id recv_count) 0))
    (invariant flow (>= (id sent) (id recv_count))))
  (module "GhostContract" (exports "GhostContract")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (ghost-assign (id sent) 0) (ghost-assign (id recv_count) 0) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id recv_count) (+ (id recv_count) 1)) (send (id R) (id x)) (ghost-assign (id sent) (+ (id sent) 1))))))))))))
