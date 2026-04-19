(cast3-file
  (interface "ChannelSlackBuf"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (interface "ChannelSlackPipe"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ChannelSlackBuf" (exports "ChannelSlackBuf")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))
  (module "ChannelSlackPipe" (exports "ChannelSlackPipe")
    (import "ChannelSlackBuf")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (bits-type (int-lit 8))) (slack (int-lit 2)))
        (new-instance "s0"
          (qualified-type "ChannelSlackBuf" "T")
          (bindings (ident "L") (ident "c")))
        (new-instance "s1"
          (qualified-type "ChannelSlackBuf" "T")
          (bindings (ident "c") (ident "R"))))))))
