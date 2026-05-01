(cast3-file
  (interface "RecordEnd"
    (type-def "point" (record-type
        (field "x" (integer #f #f 16 (0 65535)))
        (field "y" (integer #f #f 16 (0 65535)))))
    (type-def "color" (record-type
        (field "r" (integer #f #f 8 (0 255)))
        (field "g" (integer #f #f 8 (0 255)))
        (field "b" (integer #f #f 8 (0 255)))))
    (type-def "pixel" (record-type
        (field "pos" (id point))
        (field "col" (id color))
        (field "alpha" (integer #f #f 8 (0 255)))))
    (type-opaque "T" (process-type
        (port "In" - (id pixel))
        (port "Out" + (id pixel)))))
  (module "RecordEnd" (exports "RecordEnd")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "p" (id pixel)) (do
          (sequence (recv (id In) (id p)) (send (id Out) (id p)))))))))))
