(cast3-file
  (interface "StressNoField"
    (type-def "point" (record-type
        (field "x" (integer #f #f 16 (0 65535)))
        (field "y" (integer #f #f 16 (0 65535)))))
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 16 (0 65535))))))
  (module "StressNoField" (exports "StressNoField")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "p" (id point)) (sequence (assign (member-access (id p) x) 10) (send (id R) (member-access (id p) z))))))))))
