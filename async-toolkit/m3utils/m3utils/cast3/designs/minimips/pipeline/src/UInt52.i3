INTERFACE UInt52;
IMPORT Mpz;
IMPORT NativeInt, DynamicInt;
<*NOWARN*>IMPORT Word;

CONST Width    = 52;
CONST Signed   = FALSE;
VAR(*CONST*)   Min, Max : Mpz.T;
TYPE T = [ 16_0 .. 16_FFFFFFFFFFFFF ];

CONST Wide     = FALSE;

CONST Mask     = Word.Minus(Word.Shift(1, Width), 1);
CONST NotMask  = Word.Not(Mask);
CONST Brand = "UInt52";

PROCEDURE ForceRange(VAR tgt : T;  src : T);


END UInt52.
