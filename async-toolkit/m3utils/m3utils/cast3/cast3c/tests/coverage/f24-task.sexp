(cast3-file
  (interface "TaskTest"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "TaskTest" (exports "TaskTest")
    (reveal "T" (process
      (chp
        (seq
          (chp-task-def "double_send"
            (formals (formal "val" - (bits-type (int-lit 8))))
            (void-type)
            (seq
              (send (ident "R") (ident "val"))
              (send (ident "R") (ident "val"))))
          (var-decl "x" (bits-type (int-lit 8)))
          (chp-block
            (loop
              (seq
                (recv (ident "L") (ident "x"))
                (call "double_send" (ident "x")))))))))))
