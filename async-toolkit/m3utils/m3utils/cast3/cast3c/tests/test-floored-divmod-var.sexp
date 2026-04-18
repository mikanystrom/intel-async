(cast3-file
  (interface "FlooredDivModVar"
    (type-opaque "T" (process-type
        (port "A" - (int-type))
        (port "B" - (int-type))
        (port "Q" + (int-type))
        (port "R" + (int-type)))))
  (module "FlooredDivModVar" (exports "FlooredDivModVar")
    (reveal "T" (process
      (chp
        (seq
          (var-decl "a" (int-type))
          (var-decl "b" (int-type))
          (recv (ident "A") (ident "a"))
          (recv (ident "B") (ident "b"))
          (send (ident "Q") (floored-div (ident "a") (ident "b")))
          (send (ident "R") (floored-mod (ident "a") (ident "b")))))))))
