(cast3-file
  (interface "BadRecordField"
    (type-def "point" (record-type
        (field "x" (integer #f #f 16 (0 65535)))
        (field "y" (integer #f #f 16 (0 65535)))))
    (type-opaque "T" (process-type
        (port "P" - (id point))
        (port "R" + (integer #f #f 16 (0 65535))))))
  (module "BadRecordField" (exports "BadRecordField")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "p" (id point)) (sequence (recv (id P) (id p)) (send (id R) (member-access (id p) z))))))))))
