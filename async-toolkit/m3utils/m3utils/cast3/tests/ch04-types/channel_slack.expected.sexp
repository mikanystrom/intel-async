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
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
  (module "ChannelSlackPipe" (exports "ChannelSlackPipe")
    (import (ident "ChannelSlackBuf"))
    (reveal (ident "T") (process
      (subcells
        (instance "c" (channel-type (bits-type (int-lit 8))))
        (instance "s0" (instantiated-type (field-access (ident "ChannelSlackBuf") "T") (actuals (ident "L") (ident "c"))))
        (instance "s1" (instantiated-type (field-access (ident "ChannelSlackBuf") "T") (actuals (ident "c") (ident "R")))))))))
