INTERFACE UInt70;
IMPORT Mpz;
IMPORT NativeInt, DynamicInt;
<*NOWARN*>IMPORT Word;

CONST Width    = 70;
CONST Signed   = FALSE;
VAR(*CONST*)   Min, Max : Mpz.T;

TYPE T = DynamicInt.T;

CONST Wide     = TRUE;

VAR(*CONST*) Mask, NotMask : Mpz.T;

CONST Brand = "UInt70";

PROCEDURE ForceRange(VAR tgt : T;  src : T);


END UInt70.
