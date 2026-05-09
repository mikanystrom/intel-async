(cast3-file
  (interface "QualFieldChain"
    (type-def header (record-type
        (field "opcode" (integer #f #f 6 ()))
        (field "funct" (integer #f #f 6 ()))))
    (type-opaque T (process-type
        (port L - (id header))
        (port R + (integer #f #f 6 ())))))
  (module "QualFieldChain" (exports "QualFieldChain")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id h) (id header) none)) (do
          (#t (sequence (recv (id L) (id h)) (send (id R) (member-access (id h) opcode)))))))))))
