(cast3-file
  (interface "BidirPort"
    (type-opaque "T" (process-type
        (port "IO" +- (integer #f #f 8 (0 255)))
        (port "Ctl" - (boolean #f)))))
  (module "BidirPort" (exports "BidirPort")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (var-decl "read" (boolean #f)) (loop
          (seq (recv (id Ctl) (id read)) (sel
                (guard (id read)
                  (recv (id IO) (id x)))
                (guard (not (id read))
                  (send (id IO) 42))))))))))))
