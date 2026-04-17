(cast3-file
  (interface "FlooredDivMod"
    (type-opaque "T" (process-type
        (port "R" + (int-type)))))
  (module "FlooredDivMod" (exports "FlooredDivMod")
    (reveal "T" (process
      (chp
        (seq
          (send (ident "R") (floored-div (neg (int-lit 7)) (int-lit 2)))
          (send (ident "R") (floored-mod (neg (int-lit 7)) (int-lit 2)))
          (send (ident "R") (floored-div (int-lit 7) (neg (int-lit 2))))
          (send (ident "R") (floored-mod (int-lit 7) (neg (int-lit 2))))))))))
