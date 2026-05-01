(cast3-file
  (interface "ChannelRecord"
    (type-def "packet" (record-type
        (field "src" (integer #f #f 8 (0 255)))
        (field "dst" (integer #f #f 8 (0 255)))
        (field "data" (integer #f #f 32 ()))))
    (type-opaque "T" (process-type
        (port "In" - (id packet))
        (port "Out" + (id packet)))))
  (module "ChannelRecord" (exports "ChannelRecord")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "p" (id packet)) (do
          (sequence (recv (id In) (id p)) (assign (member-access (id p) src) (member-access (id p) dst)) (assign (member-access (id p) dst) 0) (send (id Out) (id p)))))))))))
