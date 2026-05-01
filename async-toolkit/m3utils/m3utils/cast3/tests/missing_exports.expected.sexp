(cast3-file
  (interface "Empty"
)
  (module "Bad" (exports (id Empty))
    (reveal (id T) (process
      (chp
        (skip))))))
