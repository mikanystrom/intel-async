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
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
  (module "ChannelSlackPipe" (exports "ChannelSlackPipe")
    (import (ident "ChannelSlackBuf"))
    (reveal "(ident "T")" (process
      (subcells
        (chan-decl "c" (channel-type (bits-type (int-lit 8))) (slack (int-lit 2)))
        (chan-decl "s0" (instantiated-type (field-access (ident "ChannelSlackBuf") "T") (actuals (ident "L") (ident "c"))))
        (chan-decl "s1" (instantiated-type (field-access (ident "ChannelSlackBuf") "T") (actuals (ident "c") (ident "R")))))))))
