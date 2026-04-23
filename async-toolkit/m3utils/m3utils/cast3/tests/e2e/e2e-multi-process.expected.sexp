(cast3-file
  (interface "Source"
    (type-opaque "T" (process-type
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (interface "Stage"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (interface "Sink"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "Pipeline"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "Source" (exports "Source")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "i" (nat-sugar-type (int-lit 8))) (seq (assign (ident "i") (int-lit 10)) (send (ident "Out") (ident "i")) (assign (ident "i") (int-lit 20)) (send (ident "Out") (ident "i")) (assign (ident "i") (int-lit 30)) (send (ident "Out") (ident "i")))))))))
  (module "Stage" (exports "Stage")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (var-decl "y" (nat-sugar-type (int-lit 8))) (seq (recv (ident "In") (ident "x")) (assign (ident "y") (add (ident "x") (int-lit 1))) (assert (eq (ident "y") (add (ident "x") (int-lit 1))) (string-lit "stage increment")) (send (ident "Out") (ident "y"))))))))))
  (module "Sink" (exports "Sink")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "v1" (nat-sugar-type (int-lit 8))) (var-decl "v2" (nat-sugar-type (int-lit 8))) (var-decl "v3" (nat-sugar-type (int-lit 8))) (seq (recv (ident "In") (ident "v1")) (assert (eq (ident "v1") (int-lit 11)) (string-lit "first value 10+1=11")) (print (ident "v1")) (recv (ident "In") (ident "v2")) (assert (eq (ident "v2") (int-lit 21)) (string-lit "second value 20+1=21")) (print (ident "v2")) (recv (ident "In") (ident "v3")) (assert (eq (ident "v3") (int-lit 31)) (string-lit "third value 30+1=31")) (print (ident "v3")) (send (ident "R") (ident "v3")))))))))
  (module "Pipeline" (exports "Pipeline")
    (reveal (ident "T") (process
      (subcells
        (chan-decl "c1" (channel-type (nat-sugar-type (int-lit 8))))
        (chan-decl "c2" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "src"
          (field-access (ident "Source") "T")
          (bindings (ident "c1")))
        (new-instance "mid"
          (field-access (ident "Stage") "T")
          (bindings (ident "c1") (ident "c2")))
        (new-instance "sink"
          (field-access (ident "Sink") "T")
          (bindings (ident "c2") (ident "R"))))))))
