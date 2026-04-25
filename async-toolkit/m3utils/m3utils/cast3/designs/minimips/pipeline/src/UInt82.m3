MODULE UInt82;

IMPORT Mpz;
IMPORT Word;
IMPORT CspDebug, Debug;
IMPORT NativeInt, DynamicInt;

PROCEDURE ForceRange(VAR tgt : T; src : T) =
  BEGIN
    Mpz.and(tgt, src, Mask);
  END ForceRange;


VAR One : T;
BEGIN
  Min := Mpz.New();
  Max := Mpz.New();
  EVAL Mpz.init_set_str(Min, "16_0", 16);
  EVAL Mpz.init_set_str(Max, "16_3FFFFFFFFFFFFFFFFFFFF", 16);
  Mask := Mpz.New();
  NotMask := Mpz.New();
  Mpz.set_ui   (Mask, 1);
  Mpz.LeftShift(Mask, Mask, Width);
  Mpz.sub_ui   (Mask, Mask, 1);
  Mpz.com      (NotMask, Mask);
  One := Mpz.NewInt(1);

END UInt82.
