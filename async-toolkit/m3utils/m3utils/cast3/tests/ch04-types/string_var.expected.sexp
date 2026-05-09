(cast3-file
  (interface "StringVar"
)
  (module "StringVar" (exports "StringVar")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id msg) (string #f) none)) (sequence (assign (id msg) "hello") (assign (id msg) (+ (id msg) " world")))))))))
