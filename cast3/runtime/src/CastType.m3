MODULE CastType;
IMPORT Mpz, Process, Text;

PROCEDURE TypeName (v : T) : TEXT =
  BEGIN
    IF v = NIL THEN RETURN "NIL" END;
    RETURN v.typeName()
  END TypeName;

PROCEDURE PrefixMatch (s, prefix : TEXT) : BOOLEAN =
  VAR plen := Text.Length(prefix); slen := Text.Length(s);
  BEGIN
    IF slen < plen THEN RETURN FALSE END;
    FOR i := 0 TO plen - 1 DO
      IF Text.GetChar(s, i) # Text.GetChar(prefix, i) THEN
        RETURN FALSE
      END
    END;
    RETURN TRUE
  END PrefixMatch;

PROCEDURE IsNumeric (v : T) : BOOLEAN =
  BEGIN
    IF v = NIL THEN RETURN FALSE END;
    VAR n := v.typeName(); BEGIN
      RETURN n # NIL AND
             (PrefixMatch(n, "nat") OR PrefixMatch(n, "int") OR
              PrefixMatch(n, "bits") OR PrefixMatch(n, "sbits"))
    END
  END IsNumeric;

PROCEDURE Width (<*UNUSED*> v : T) : CARDINAL =
  BEGIN
    Process.Crash("CastType.Width: not a fixed-width type");
    <*ASSERT FALSE*>
  END Width;

PROCEDURE ToInteger (<*UNUSED*> v : T) : INTEGER =
  BEGIN
    Process.Crash("CastType.ToInteger: not numeric");
    <*ASSERT FALSE*>
  END ToInteger;

PROCEDURE ToMpz (<*UNUSED*> v : T) : Mpz.T =
  BEGIN
    Process.Crash("CastType.ToMpz: not numeric");
    <*ASSERT FALSE*>
  END ToMpz;

PROCEDURE IsTrue (<*UNUSED*> v : T) : BOOLEAN =
  BEGIN
    Process.Crash("CastType.IsTrue: not a CastBool");
    <*ASSERT FALSE*>
  END IsTrue;

BEGIN
END CastType.
