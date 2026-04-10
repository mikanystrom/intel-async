(cast3-file
  (interface "AbstractPC"
    (type-def "ConcretePC" (bits-type (int-lit 32)))
    (type-def "AbstractPC" (nat-unbounded))
    (abstraction-forward "ConcretePC" "AbstractPC"
      (alpha "alpha"
        (formals (formal "c" - (bits-type (int-lit 32))))
        (nat-unbounded))
      (gamma "gamma"
        (formals (formal "a" - (nat-unbounded)))
        (bits-type (int-lit 32)))))
  (module "AbstractPC" (exports "AbstractPC")
    (abstraction "ConcretePC" "AbstractPC"
      (alpha "alpha"
        (formals (formal "c" - (bits-type (int-lit 32))))
        (nat-unbounded)
        (assign (ident "alpha") (ident "c")))
      (gamma "gamma"
        (formals (formal "a" - (nat-unbounded)))
        (bits-type (int-lit 32))
        (assign (ident "gamma") (ident "a"))))))
