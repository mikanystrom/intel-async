MODULE UInt51;

IMPORT Mpz;
IMPORT Word;
IMPORT CspDebug, Debug;
IMPORT NativeInt, DynamicInt;

PROCEDURE ForceRange(VAR tgt : T; src : T) =
  BEGIN tgt := Word.And(src, Mask) END ForceRange;


VAR One : T;
BEGIN
  Min := Mpz.New();
  Max := Mpz.New();
  Mpz.init_set_si(Min, 16_0);
  Mpz.init_set_si(Max, 16_7FFFFFFFFFFFF);
  One := 1;
END UInt51.
