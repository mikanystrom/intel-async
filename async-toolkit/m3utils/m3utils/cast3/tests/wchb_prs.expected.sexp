(cast3-file
  (interface "WCHB"
    (type-opaque "T"
      (process-type
        (port "Li" - (bool-type))
        (port "Lo" + (bool-type))
        (port "Ri" - (bool-type))
        (port "Ro" + (bool-type)))))
  (module "WCHBSpec" (exports "WCHB")
    (reveal "T" (process
      (chp
        (seq
          (var-decl-init "v" (bool-type) (bool-lit false))
          (loop
            (seq
              (sel
                (guard (not (ident "v"))
                  (seq
                    (recv (ident "Li") (ident "v"))
                    (send (ident "Lo") (bool-lit true))))
                (guard (ident "v")
                  (seq
                    (recv (ident "Ri") (ident "v"))
                    (send (ident "Ro") (bool-lit true)))))
              (send (ident "Lo") (bool-lit false))
              (send (ident "Ro") (bool-lit false)))))))))
  (module "WCHBPRS" (exports "WCHB")
    (reveal "T" (process
      (prs "Li & ~Ro -> Ro+\n~Li -> Ro-\nRi -> Lo+\n~Ri -> Lo-")))))
