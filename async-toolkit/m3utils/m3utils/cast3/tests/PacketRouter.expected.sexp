(cast3-file
  (interface "PacketRouter"
    (type-def "header" (record-type
        (field "src" (integer #f #f 8 (0 255)))
        (field "dst" (integer #f #f 8 (0 255)))
        (field "data" (integer #f #f 32 ()))))
    (type-opaque "T" (process-type
        (port "L" - (id header))
        (port "R" + (id header))
        (port "Drop" + (boolean #f)))))
  (module "PacketRouter" (exports "PacketRouter")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "h" (id header)) (sequence (recv (id L) (id h)) (nondet-if
                (guard (!= (member-access (id h) dst) 0)
                  (sequence (send (id R) (id h)) (send (id Drop) #f)))
                (guard (== (member-access (id h) dst) 0)
                  (send (id Drop) #t))))))))))))
