(cast3-file
  (interface "ChannelSlackBuf"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (interface "ChannelSlackPipe"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "ChannelSlackBuf" (exports "ChannelSlackBuf")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (id x))))))))))
  (module "ChannelSlackPipe" (exports "ChannelSlackPipe")
    (import (id ChannelSlackBuf))
    (reveal (id T) (process
      (subcells
        (chan-decl c (slack 2))
        (instance s0 (instantiated-type (member-access (id ChannelSlackBuf) T) (actuals (id L) (id c))))
        (instance s1 (instantiated-type (member-access (id ChannelSlackBuf) T) (actuals (id c) (id R)))))))))
