(cast3-file
  (interface "RecordDefaultInit"
    (type-def instr (record-type
        (field "opcode" (integer #f #f 6 ()) 0)
        (field "funct" (integer #f #f 6 ()) 0)
        (field "rs" (integer #f #f 5 ()) 0)))))
