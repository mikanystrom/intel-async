;; counted-loop-e2e.sexp — E2E test for CHP-3 sequential counted loop.
;;
;; Producer: sum = 0; <i : 10 : sum := sum + i>; R!sum
;; Expected: 0+1+...+9 = 45.  Then 255 as halt sentinel.
;;
;; Covers the adapter translation (elab-loop) -> (sequential-loop ...)
;; and cspc's FOR-loop codegen in compile6!/do-m3!.

(flat-design
  (process "Source" "T"
    (ports (port "R" + (nat-sugar-type (int-lit 8))))
    (chp
      (seq
        (var-decl "sum" (nat-sugar-type (int-lit 8)))
        (assign (ident "sum") (int-lit 0))
        (elab-loop "i" (range (int-lit 0) (int-lit 9))
          (assign (ident "sum") (add (ident "sum") (ident "i"))))
        (loop
          (seq
            (send (ident "R") (ident "sum"))
            (send (ident "R") (int-lit 255)))))))

  (process "Sink" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "v" (nat-sugar-type (int-lit 8)))
          (recv (ident "L") (ident "v"))
          (print (ident "v"))))))

  (process "CountedTest" "T"
    (ports)
    (subcells
      (chan-decl "a" (channel-type (nat-sugar-type (int-lit 8))) (slack (int-lit 2)))
      (instance "src"  (named-type "Source") (actuals) (bindings (ident "a")))
      (instance "sink" (named-type "Sink")   (actuals) (bindings (ident "a"))))))
