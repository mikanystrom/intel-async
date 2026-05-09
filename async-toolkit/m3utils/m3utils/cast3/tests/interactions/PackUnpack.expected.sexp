(cast3-file
  (interface "PackUnpack"
    (type-def header (record-type
        (field "opcode" (integer #f #f 6 ()))
        (field "rs" (integer #f #f 5 ()))
        (field "rt" (integer #f #f 5 ()))))
    (type-opaque T (process-type
        (port L - (integer #f #f 16 ()))
        (port R + (integer #f #f 16 ())))))
  (module "PackUnpack" (exports "PackUnpack")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id raw) (integer #f #f 16 ()) none)) (var1 (decl1 (id h) (id header) none)) (do
          (#t (sequence (recv (id L) (id raw)) (assign (id h) (unpack (id raw) (id header))) (send (id R) (apply (id pack) (id h))))))))))))
