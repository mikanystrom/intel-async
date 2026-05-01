(cast3-file
  (interface "WordData"
    (type-def "T" (integer #f #f 32 ())))
  (interface "ByteData"
    (type-def "T" (integer #f #f 8 (0 255))))
  (generic-interface "FIFO" (params (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (member-access (id Elem) T))
        (port "Deq" + (member-access (id Elem) T)))))
  (module "FIFO" (exports "FIFO")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (member-access (id Elem) T)) (do
          (sequence (recv (id Enq) (id x)) (send (id Deq) (id x))))))))))
  (interface-inst "WordFIFO" (instantiated-type (id FIFO) (actuals (id WordData)))
)
  (interface-inst "ByteFIFO" (instantiated-type (id FIFO) (actuals (id ByteData)))
))
