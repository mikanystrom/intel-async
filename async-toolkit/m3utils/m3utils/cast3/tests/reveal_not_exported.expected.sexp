(cast3-file
  (interface "RevealNotExported"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "RevealNotExported" (exports "RevealNotExported")
    (reveal (id Q) (process
      (chp
        (skip))))))
