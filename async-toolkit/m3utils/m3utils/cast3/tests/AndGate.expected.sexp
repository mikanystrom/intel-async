(cast3-file
  (interface "AndGate"
    (type-opaque "T" (process-type
        (port "A" - (boolean #f))
        (port "B" - (boolean #f))
        (port "Y" + (boolean #f)))))
  (module "AndGateBeh" (exports (id AndGate))
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "a" (boolean #f)) (var-decl "b" (boolean #f)) (sequence (parallel (recv (id A) (id a)) (recv (id B) (id b))) (send (id Y) (& (id a) (id b)))))))))))
  (module "AndGatePRS" (exports (id AndGate))
    (reveal (id T) (process
      (prs "A & B -> Y+\n~A | ~B -> Y-")))))
