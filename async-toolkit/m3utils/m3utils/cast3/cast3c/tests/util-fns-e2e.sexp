(flat-design
  (process "UtilFns" "T"
    (ports (port "A" - (nat-sugar-type (int-lit 8)))
           (port "B" - (nat-sugar-type (int-lit 8)))
           (port "MinR" + (nat-sugar-type (int-lit 8)))
           (port "MaxR" + (nat-sugar-type (int-lit 8)))
           (port "AbsR" + (nat-sugar-type (int-lit 8)))
           (port "LogR" + (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "a" (nat-sugar-type (int-lit 8)))
          (var-decl "b" (nat-sugar-type (int-lit 8)))
          (var-decl "mn" (nat-sugar-type (int-lit 8)))
          (var-decl "mx" (nat-sugar-type (int-lit 8)))
          (var-decl "ab" (nat-sugar-type (int-lit 8)))
          (var-decl "lg" (nat-sugar-type (int-lit 8)))
          (recv (ident "A") (ident "a"))
          (recv (ident "B") (ident "b"))
          (assign (ident "mn") (call "min" (ident "a") (ident "b")))
          (assign (ident "mx") (call "max" (ident "a") (ident "b")))
          (assign (ident "ab") (call "abs" (ident "a")))
          (assign (ident "lg") (call "log2" (ident "a")))
          (send (ident "MinR") (ident "mn"))
          (send (ident "MaxR") (ident "mx"))
          (send (ident "AbsR") (ident "ab"))
          (send (ident "LogR") (ident "lg"))))))

  (process "Source" "T"
    (ports (port "A" + (nat-sugar-type (int-lit 8)))
           (port "B" + (nat-sugar-type (int-lit 8))))
    (chp
      (seq
        (send (ident "A") (int-lit 7))
        (send (ident "B") (int-lit 3))
        (send (ident "A") (int-lit 5))
        (send (ident "B") (int-lit 9)))))

  (process "Sink" "T"
    (ports (port "L" - (nat-sugar-type (int-lit 8))))
    (chp
      (loop
        (seq
          (var-decl "v" (nat-sugar-type (int-lit 8)))
          (recv (ident "L") (ident "v"))
          (print (ident "v"))))))

  (process "UtilTest" "T"
    (ports)
    (subcells
      (chan-decl "ca" (channel-type (nat-sugar-type (int-lit 8))))
      (chan-decl "cb" (channel-type (nat-sugar-type (int-lit 8))))
      (chan-decl "cmin" (channel-type (nat-sugar-type (int-lit 8))))
      (chan-decl "cmax" (channel-type (nat-sugar-type (int-lit 8))))
      (chan-decl "cabs" (channel-type (nat-sugar-type (int-lit 8))))
      (chan-decl "clog" (channel-type (nat-sugar-type (int-lit 8))))
      (instance "src" (named-type "Source")
        (actuals) (bindings (ident "ca") (ident "cb")))
      (instance "dut" (named-type "UtilFns")
        (actuals) (bindings (ident "ca") (ident "cb")
                           (ident "cmin") (ident "cmax")
                           (ident "cabs") (ident "clog")))
      (instance "sink_min" (named-type "Sink") (actuals) (bindings (ident "cmin")))
      (instance "sink_max" (named-type "Sink") (actuals) (bindings (ident "cmax")))
      (instance "sink_abs" (named-type "Sink") (actuals) (bindings (ident "cabs")))
      (instance "sink_log" (named-type "Sink") (actuals) (bindings (ident "clog"))))))
