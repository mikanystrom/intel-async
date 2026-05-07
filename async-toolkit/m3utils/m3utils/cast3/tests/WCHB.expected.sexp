(cast3-file
  (interface "WCHB"
    (type-opaque "T" (process-type
        (port "Li" - (boolean #f))
        (port "Lo" + (boolean #f))
        (port "Ri" - (boolean #f))
        (port "Ro" + (boolean #f)))))
  (module "WCHBSpec" (exports (id WCHB))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id v) (boolean #f) none)) (sequence (assign (id v) #f) (do
          (sequence (nondet-if
                ((not (id v))
                  (sequence (recv (id Li) (id v)) (send (id Lo) #t)))
                ((id v)
                  (sequence (recv (id Ri) (id v)) (send (id Ro) #t)))) (send (id Lo) #f) (send (id Ro) #f)))))))))
  (module "WCHBPRS" (exports (id WCHB))
    (reveal (id T) (process
      (prs "Li & ~Ro -> Ro+
~Li -> Ro-
Ri -> Lo+
~Ri -> Lo-")))))
