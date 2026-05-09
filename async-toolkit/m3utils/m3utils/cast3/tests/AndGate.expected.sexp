(cast3-file
  (interface "AndGate"
    (type-opaque T (process-type
        (port A - (boolean #f))
        (port B - (boolean #f))
        (port Y + (boolean #f)))))
  (module "AndGateBeh" (exports (id AndGate))
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id a) (boolean #f) none)) (var1 (decl1 (id b) (boolean #f) none)) (sequence (parallel (recv (id A) (id a)) (recv (id B) (id b))) (send (id Y) (& (id a) (id b)))))))))))
  (module "AndGatePRS" (exports (id AndGate))
    (reveal (id T) (process
      (prs A & B -> Y+
~A | ~B -> Y-)))))
