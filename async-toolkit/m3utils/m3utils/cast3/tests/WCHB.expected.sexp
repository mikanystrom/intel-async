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
        (chp-block (seq (var-decl "v" (boolean #f)) (seq (assign (id v) #f) (loop
          (seq (sel
                (guard (not (id v))
                  (seq (recv (id Li) (id v)) (send (id Lo) #t)))
                (guard (id v)
                  (seq (recv (id Ri) (id v)) (send (id Ro) #t)))) (send (id Lo) #f) (send (id Ro) #f))))))))))
  (module "WCHBPRS" (exports (id WCHB))
    (reveal (id T) (process
      (prs "Li & ~Ro -> Ro+\n~Li -> Ro-\nRi -> Lo+\n~Ri -> Lo-")))))
