(cast3-file
  (interface "PackUnpack"
    (type-def "opfield" (integer #f #f 6 ()))
    (type-def "regidx" (integer #f #f 5 ()))
    (type-def "rtype" (record-type
        (field "op" (id opfield))
        (field "rs" (id regidx))
        (field "rt" (id regidx))
        (field "rd" (id regidx))
        (field "sa" (integer #f #f 5 ()))
        (field "fn" (id opfield))))
    (type-opaque "T" (process-type
        (port "Instr" - (integer #f #f 32 ()))
        (port "Op" + (id opfield))
        (port "Rs" + (id regidx)))))
  (module "PackUnpack" (exports "PackUnpack")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "instr" (integer #f #f 32 ())) (var-decl "fields" (id rtype)) (sequence (recv (id Instr) (id instr)) (assign (id fields) (unpack (id instr) (id rtype))) (send (id Op) (member-access (id fields) op)) (send (id Rs) (member-access (id fields) rs))))))))))
