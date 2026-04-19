(cast3-file
  (interface "RecordTrailingSemi"
    (type-def "packet" (record-type
        (field "src" (nat-sugar-type (int-lit 8)))
        (field "dst" (nat-sugar-type (int-lit 8)))
        (field "data" (bits-type (int-lit 32)))))))
