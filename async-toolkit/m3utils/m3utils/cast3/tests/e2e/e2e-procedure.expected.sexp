(cast3-file
  (interface "ProcTest"
    (type-def result (record-type
        (field "lo" (integer #f #f 8 (0 255)))
        (field "hi" (integer #f #f 8 (0 255)))))
    (func-forward split
      (formals (formal "x" - (integer #f #f 16 (0 65535))))
      (id result))
    (type-opaque T (process-type
        (port L - (integer #f #f 16 (0 65535)))
        (port Lo + (integer #f #f 8 (0 255)))
        (port Hi + (integer #f #f 8 (0 255))))))
  (module "ProcTest" (exports "ProcTest")
    (func-def split
      (formals (formal "x" - (integer #f #f 16 (0 65535))))
      (id result)
      (sequence (assign (member-access (id split) lo) (& (id x) 255)) (assign (member-access (id split) hi) (& (>> (id x) 8) 255))))
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id r) (id result) none)) (sequence (recv (id L) (id x)) (assign (id r) (apply (id split) (id x))) (eval (apply (id assert) (== (member-access (id r) lo) (& (id x) 255)) "lo byte correct")) (eval (apply (id assert) (== (member-access (id r) hi) (& (>> (id x) 8) 255)) "hi byte correct")) (send (id Lo) (member-access (id r) lo)) (send (id Hi) (member-access (id r) hi)))))))))))
