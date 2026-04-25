INTERFACE UInt77;
IMPORT Mpz;
IMPORT NativeInt, DynamicInt;
<*NOWARN*>IMPORT Word;

CONST Width    = 77;
CONST Signed   = FALSE;
VAR(*CONST*)   Min, Max : Mpz.T;

TYPE T = DynamicInt.T;

CONST Wide     = TRUE;

VAR(*CONST*) Mask, NotMask : Mpz.T;

CONST Brand = "UInt77";

PROCEDURE ForceRange(VAR tgt : T;  src : T);


END UInt77.
