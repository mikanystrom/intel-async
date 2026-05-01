(cast3-file
  (interface "BadEncoding"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-def "color_rep" (represents-type (id color) (encoding-explicit ("color.red" 1) ("color.green" 1) ("color.blue" 2))))))
