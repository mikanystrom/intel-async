(cast3-file
  (interface "WCHB"
    (type-opaque "T" (process-type
        (port "Li" - (bool-type))
        (port "Lo" + (bool-type))
        (port "Ri" - (bool-type))
        (port "Ro" + (bool-type)))))
  (module "WCHBSpec" (exports (ident "WCHB"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "v" (bool-type)) (seq (assign (ident "v") (bool-lit #f)) (loop
          (seq (sel
                (guard (bit-not (ident "v"))
                  (seq (recv (ident "Li") (ident "v")) (send (ident "Lo") (bool-lit #t))))
                (guard (ident "v")
                  (seq (recv (ident "Ri") (ident "v")) (send (ident "Ro") (bool-lit #t))))) (send (ident "Lo") (bool-lit #f)) (send (ident "Ro") (bool-lit #f)))))))))))
  (module "WCHBPRS" (exports (ident "WCHB"))
    (reveal (ident "T") (process
      (prs "Li & ~Ro -> Ro+\n~Li -> Ro-\nRi -> Lo+\n~Ri -> Lo-")))))
