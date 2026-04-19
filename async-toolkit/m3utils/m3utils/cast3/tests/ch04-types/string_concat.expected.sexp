(cast3-file
  (interface "StringConcat"
    (const-def "s1" (add (add (string-lit "hello") (string-lit " ")) (string-lit "world")))
    (const-def "s2" (add (int-lit 42) (string-lit " is the answer")))
    (const-def "s3" (add (string-lit "value: ") (int-lit 99)))))
