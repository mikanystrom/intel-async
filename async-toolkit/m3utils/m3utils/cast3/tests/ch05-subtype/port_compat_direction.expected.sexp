(cast3-file
  (interface "PortCompatSource"
    (type-opaque T (process-type
        (port Out + (integer #f #f 8 (0 255))))))
  (interface "PortCompatSink"
    (type-opaque T (process-type
        (port In - (integer #f #f 8 (0 255))))))
  (interface "PortCompatTop"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "PortCompatSource" (exports "PortCompatSource")
    (reveal (id T) (process
      (chp
        (send (id Out) 42)))))
  (module "PortCompatSink" (exports "PortCompatSink")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id In) (id x)) skip))))))
  (module "PortCompatTop" (exports "PortCompatTop")
    (import (id PortCompatSource))
    (import (id PortCompatSink))
    (reveal (id T) (process
      (subcells
        (chan-decl c (slack 1))
        (instance src (instantiated-type (member-access (id PortCompatSource) T) (actuals (id c))))
        (instance snk (instantiated-type (member-access (id PortCompatSink) T) (actuals (id c)))))))))
