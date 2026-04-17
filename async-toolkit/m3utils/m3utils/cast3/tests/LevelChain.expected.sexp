(cast3-file
  (interface "LevelChain"
    (type-def "MathWord" (int-unbounded))
    (type-def "BitsWord" (bits-type (int-lit 32)))
    (type-def "ChunkWord" (array-type (int-lit 0) (int-lit 15) (bits-type (int-lit 2))))
    (abstraction-forward "BitsWord" "MathWord"
      (alpha "bits_alpha"
        (formals (formal "c" - (bits-type (int-lit 32))))
        (int-unbounded))
      (gamma "bits_gamma"
        (formals (formal "a" - (int-unbounded)))
        (bits-type (int-lit 32))))
    (abstraction-forward "ChunkWord" "BitsWord"
      (alpha "chunk_alpha"
        (formals (formal "c" - (array-type (int-lit 0) (int-lit 15) (bits-type (int-lit 2)))))
        (bits-type (int-lit 32)))
      (gamma "chunk_gamma"
        (formals (formal "a" - (bits-type (int-lit 32))))
        (array-type (int-lit 0) (int-lit 15) (bits-type (int-lit 2))))))
  (module "LevelChain" (exports "LevelChain")
    (abstraction "BitsWord" "MathWord"
      (alpha "bits_alpha"
        (formals (formal "c" - (bits-type (int-lit 32))))
        (int-unbounded)
        (assign (ident "bits_alpha") (ident "c")))
      (gamma "bits_gamma"
        (formals (formal "a" - (int-unbounded)))
        (bits-type (int-lit 32))
        (assign (ident "bits_gamma") (ident "a"))))
    (abstraction "ChunkWord" "BitsWord"
      (alpha "chunk_alpha"
        (formals (formal "c" - (array-type (int-lit 0) (int-lit 15) (bits-type (int-lit 2)))))
        (bits-type (int-lit 32))
        (seq (var-decl-init "v" (bits-type (int-lit 32)) (int-lit 0)) (var-decl-init "i" (nat-type (int-lit 0) (int-lit 15)) (int-lit 0)) (loop
          (sel
                (guard (lt (ident "i") (int-lit 16))
                  (seq (assign (ident "v") (bit-or (ident "v") (lshift (array-access (ident "c") (ident "i")) (mul (ident "i") (int-lit 2))))) (assign (ident "i") (add (ident "i") (int-lit 1))))))) (assign (ident "chunk_alpha") (ident "v"))))
      (gamma "chunk_gamma"
        (formals (formal "a" - (bits-type (int-lit 32))))
        (array-type (int-lit 0) (int-lit 15) (bits-type (int-lit 2)))
        (seq (var-decl "r" (array-type (int-lit 0) (int-lit 15) (bits-type (int-lit 2)))) (var-decl-init "i" (nat-type (int-lit 0) (int-lit 15)) (int-lit 0)) (loop
          (sel
                (guard (lt (ident "i") (int-lit 16))
                  (seq (assign (array-access (ident "r") (ident "i")) (bit-and (rshift (ident "a") (mul (ident "i") (int-lit 2))) (int-lit 3))) (assign (ident "i") (add (ident "i") (int-lit 1))))))) (assign (ident "chunk_gamma") (ident "r")))))))
