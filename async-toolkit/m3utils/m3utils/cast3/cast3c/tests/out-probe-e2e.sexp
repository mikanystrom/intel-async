;; out-probe-e2e.sexp — output probe end-to-end test.
;;
;; Exercises #R on an output port per FCSP semantics:
;;   #R is true when a send on R would execute without blocking.
;;
;; With slack=2 on the a channel, the first few sends complete
;; immediately; when the Sink drains, more become possible.  The
;; Source uses the output probe as a guard to send 0..4 before
;; terminating.  Expected output: "0 1 2 3 4" followed by HALT.

(flat-design
  (process "Source" "T"
    (ports (port "R" + (nat-sugar-type (int-lit 8))))
    (chp
      (seq
        (var-decl "i" (nat-sugar-type (int-lit 8)))
        (assign (ident "i") (int-lit 0))
        (loop
          (sel
            (guard (&& (lt (ident "i") (int-lit 5)) (probe (ident "R")))
              (seq
                (send (ident "R") (ident "i"))
                (assign (ident "i") (add (ident "i") (int-lit 1)))))
            (guard (ge (ident "i") (int-lit 5))
              (send (ident "R") (int-lit 255))))))))

  (process "Sink" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "v" (nat-sugar-type (int-lit 8)))
          (recv (ident "L") (ident "v"))
          (print (ident "v"))))))

  (process "OutProbeTest" "T"
    (ports)
    (subcells
      (chan-decl "a" (channel-type (nat-sugar-type (int-lit 8))) (slack (int-lit 2)))
      (instance "src" (named-type "Source")
        (actuals)
        (bindings (ident "a")))
      (instance "sink" (named-type "Sink")
        (actuals)
        (bindings (ident "a"))))))
