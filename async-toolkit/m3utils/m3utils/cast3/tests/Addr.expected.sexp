(cast3-file
  (interface "Addr"
    (type-opaque "T" (integer #f #f 64 ())))
  (interface "AddrSpec"
    (import (id Addr))
    (type-opaque "T" (process-type
        (port "A" - (member-access (id Addr) T))
        (port "R" + (member-access (id Addr) T)))))
  (module "Addr" (exports "Addr")
    (reveal (id T) (integer #f #f () (0 (- (** 2 48) 1)))))
  (module "AddrSpec" (exports "AddrSpec")
    (import (id Addr))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (member-access (id Addr) T)) (do
          (sequence (recv (id A) (id a)) (send (id R) (id a)))))))))))
