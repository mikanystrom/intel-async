(cast3-file
  (interface "StringConcat"
    (const-def s1 (+ (+ "hello" " ") "world"))
    (const-def s2 (+ 42 " is the answer"))
    (const-def s3 (+ "value: " 99))))
