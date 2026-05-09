(cast3-file
  (interface "ChannelBasicBuf"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (interface "ChannelBasicPipe"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ChannelBasicBuf" (exports "ChannelBasicBuf")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (id x))))))))))
  (module "ChannelBasicPipe" (exports "ChannelBasicPipe")
    (import (id ChannelBasicBuf))
    (reveal (id T) (process
      (subcells
        (chan-decl c (slack 1))
        (instance s0 (instantiated-type (member-access (id ChannelBasicBuf) T) (actuals (id L) (id c))))
        (instance s1 (instantiated-type (member-access (id ChannelBasicBuf) T) (actuals (id c) (id R)))))))))
