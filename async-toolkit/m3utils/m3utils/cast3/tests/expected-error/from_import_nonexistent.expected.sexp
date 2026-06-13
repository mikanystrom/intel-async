(cast3-file (interface FromBad (from-import (id FakeModule) nonexistent) (type-opaque T (process-type))) (module FromBad (exports FromBad) (reveal (id T) (process (chp skip)))))
