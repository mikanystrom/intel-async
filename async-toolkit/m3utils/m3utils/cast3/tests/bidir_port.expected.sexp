(cast3-file
  (interface "BidirPort"
    (type-opaque "T" (process-type
        (port "IO" +- (integer #f #f 8 (0 255)))
        (port "Ctl" - (boolean #f)))))
  (module "BidirPort" (exports "BidirPort")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (var-decl "read" (boolean #f)) (do
          (sequence (recv (id Ctl) (id read)) (nondet-if
                (guard (id read)
                  (recv (id IO) (id x)))
                (guard (not (id read))
                  (send (id IO) 42))))))))))))
