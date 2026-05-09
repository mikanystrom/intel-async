(cast3-file
  (interface "PrsBlock"
    (type-opaque T (process-type
        (port A - (boolean #f))
        (port B - (boolean #f))
        (port Y + (boolean #f)))))
  (module "PrsBlock" (exports "PrsBlock")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (boolean #f) none)) (var1 (decl1 (id b) (boolean #f) none)) (do
          (#t (sequence (parallel (recv (id A) (id a)) (recv (id B) (id b))) (send (id Y) (& (id a) (id b))))))))       (prs A & B -> Y+
~A | ~B -> Y-)))))
