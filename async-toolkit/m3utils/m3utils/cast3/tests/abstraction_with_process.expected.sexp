(cast3-file
  (interface "MemLevel"
    (type-def "ConcreteMem" (array-type (int-lit 0) (int-lit 255) (bits-type (int-lit 8))))
    (type-def "AbstractMem" (array-type (int-lit 0) (int-lit 255) (nat-unbounded)))
    (abstraction-forward "ConcreteMem" "AbstractMem"
      (alpha "mem_alpha"
        (formals (formal "c" - (named-type "ConcreteMem")))
        (named-type "AbstractMem"))
      (gamma "mem_gamma"
        (formals (formal "a" - (named-type "AbstractMem")))
        (named-type "ConcreteMem")))
    (type-opaque "T" (process-type)))
  (module "MemLevel" (exports "MemLevel")
    (abstraction "ConcreteMem" "AbstractMem"
      (alpha "mem_alpha"
        (formals (formal "c" - (named-type "ConcreteMem")))
        (named-type "AbstractMem")
        (assign (ident "mem_alpha") (ident "c")))
      (gamma "mem_gamma"
        (formals (formal "a" - (named-type "AbstractMem")))
        (named-type "ConcreteMem")
        (assign (ident "mem_gamma") (ident "a"))))
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (assign (ident "x") (int-lit 42)) (print (ident "x"))))))))
