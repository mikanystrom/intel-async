(cast3-file
  (interface "RecordDefaultInit"
    (type-def "instr" (record-type
        (field "opcode" (bits-type (int-lit 6)) (int-lit 0))
        (field "funct" (bits-type (int-lit 6)) (int-lit 0))
        (field "rs" (bits-type (int-lit 5)) (int-lit 0))))))
