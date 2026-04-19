(cast3-file
  (interface-inst "Buf8" "GenBuffer" (actuals (int-lit 8)))
  (interface-inst "Buf16" "GenBuffer" (actuals (int-lit 16)))
  (interface "GenUser"
    (import "Buf8")
    (import "Buf16")
    (type-def "T8" (qualified-type "Buf8" "T"))
    (type-def "T16" (qualified-type "Buf16" "T"))))
