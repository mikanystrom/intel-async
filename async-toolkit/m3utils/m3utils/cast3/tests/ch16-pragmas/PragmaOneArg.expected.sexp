(cast3-file
  (interface "PragmaOneArg"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "PragmaOneArg" (exports "PragmaOneArg")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (pragma insert_skid ((id L))) (send (id R) (id x)))))))))))
