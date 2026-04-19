(cast3-file
  (interface "ChannelBasicBuf"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (interface "ChannelBasicPipe"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ChannelBasicBuf" (exports "ChannelBasicBuf")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))
  (module "ChannelBasicPipe" (exports "ChannelBasicPipe")
    (import "ChannelBasicBuf")
    (reveal "T" (process
      (subcells
        (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "s0"
          (qualified-type "ChannelBasicBuf" "T")
          (bindings (ident "L") (ident "c")))
        (new-instance "s1"
          (qualified-type "ChannelBasicBuf" "T")
          (bindings (ident "c") (ident "R"))))))))
