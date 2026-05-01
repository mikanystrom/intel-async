(cast3-file
  (interface "PrsBlock"
    (type-opaque "T" (process-type
        (port "A" - (boolean #f))
        (port "B" - (boolean #f))
        (port "Y" + (boolean #f)))))
  (module "PrsBlock" (exports "PrsBlock")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (boolean #f)) (var-decl "b" (boolean #f)) (do
          (sequence (parallel (recv (id A) (id a)) (recv (id B) (id b))) (send (id Y) (& (id a) (id b))))))))       (prs "A & B -> Y+\n~A | ~B -> Y-")))))
