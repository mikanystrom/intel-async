(cast3-file
  (interface "EmptyRecord"
    (type-def "empty" (record-type))
    (type-opaque "T" (process-type)))
  (module "EmptyRecord" (exports "EmptyRecord")
    (reveal (id T) (process
      (chp
        (skip))))))
