INTERFACE UInt8;
IMPORT Mpz;
IMPORT NativeInt, DynamicInt;
<*NOWARN*>IMPORT Word;

CONST Width    = 8;
CONST Signed   = FALSE;
VAR(*CONST*)   Min, Max : Mpz.T;
TYPE T = [ 0 .. 16_FF ];

CONST Wide     = FALSE;

CONST Mask     = Word.Minus(Word.Shift(1, Width), 1);
CONST NotMask  = Word.Not(Mask);
CONST Brand = "UInt8";

PROCEDURE ForceRange(VAR tgt : T;  src : T);
PROCEDURE Copy(VAR dst : T; READONLY src : T);
PROCEDURE Init(VAR x : T);

<*NOWARN*>TYPE NativeT  = NativeInt.T;
<*NOWARN*>TYPE DynamicT = DynamicInt.T;

END UInt8.
