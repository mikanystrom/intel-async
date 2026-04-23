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
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
  (module "ChannelBasicPipe" (exports "ChannelBasicPipe")
    (import (ident "ChannelBasicBuf"))
    (reveal (ident "T") (process
      (subcells
        (instance "c" (channel-type (nat-sugar-type (int-lit 8))))
        (instance "s0" (instantiated-type (field-access (ident "ChannelBasicBuf") "T") (actuals (ident "L") (ident "c"))))
        (instance "s1" (instantiated-type (field-access (ident "ChannelBasicBuf") "T") (actuals (ident "c") (ident "R")))))))))
