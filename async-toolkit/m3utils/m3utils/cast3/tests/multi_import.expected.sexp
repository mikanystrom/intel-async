(cast3-file
  (interface "Defs"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "byte" (bits-type (int-lit 8)))
    (type-def "flag" (bool-type)))
  (interface "Aux"
    (type-def "addr" (bits-type (int-lit 16))))
  (module "Main" (exports "Main")
    (import "Defs")
    (import "Aux")
    (from-import "Defs" "word")
    (from-import "Defs" "byte")))
