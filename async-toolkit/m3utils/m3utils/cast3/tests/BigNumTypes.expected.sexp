(cast3-file
  (interface "BigNumTypes"
    (const-def "SMALL" 0)
    (const-def "ONE" 1)
    (const-def "BYTE" 255)
    (const-def "WORD32" (- (** 2 32) 1))
    (const-def "MAX63" (- (** 2 63) 1))
    (const-def "MAX64" (- (** 2 64) 1))
    (const-def "OVER64" (** 2 64))
    (const-def "MAX128" (- (** 2 128) 1))
    (const-def "MAX256" (- (** 2 256) 1))
    (const-def "HUGE" (** 2 512))
    (type-def "tiny0" (integer #f #f 0 (0 0)))
    (type-def "tiny1" (integer #f #f 1 (0 1)))
    (type-def "bit1" (integer #f #f 1 ()))
    (type-def "w63" (integer #f #f () (0 (- (** 2 63) 1))))
    (type-def "w64" (integer #f #f () (0 (- (** 2 64) 1))))
    (type-def "over64" (integer #f #f () (0 (** 2 64))))
    (type-def "w65" (integer #f #f 65 ()))
    (type-def "w128" (integer #f #f 128 ()))
    (type-def "w256" (integer #f #f 256 ()))
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f () (0 (- (** 2 128) 1))))
        (port "B" + (integer #f #f 256 ())))))
  (module "BigNumTypes" (exports "BigNumTypes")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f () (0 (- (** 2 128) 1)))) (var-decl "y" (integer #f #f 256 ())) (do
          (sequence (recv (id A) (id x)) (assign (id y) 0) (send (id B) (id y)))))))))))
