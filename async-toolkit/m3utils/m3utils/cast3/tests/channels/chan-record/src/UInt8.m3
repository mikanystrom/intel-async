MODULE UInt8;
IMPORT Mpz;
IMPORT Word;
<*NOWARN*>IMPORT CspDebug;
<*NOWARN*>IMPORT NativeInt, DynamicInt;

PROCEDURE ForceRange(VAR tgt : T; src : T) =
  BEGIN tgt := Word.And(src, Mask) END ForceRange;

PROCEDURE Copy(VAR dst : T; READONLY src : T) =
  BEGIN dst := src END Copy;
PROCEDURE Init(<*UNUSED*>VAR x : T) =
  BEGIN END Init;

VAR One : T;
BEGIN
  Min := Mpz.New();
  Max := Mpz.New();
  Mpz.init_set_si(Min, 0);
  Mpz.init_set_si(Max, 16_FF);
  One := 1;
END UInt8.
