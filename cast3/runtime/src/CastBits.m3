MODULE CastBits;
IMPORT Mpz, Word, Process, Fmt;
IMPORT CastType;

REVEAL
  T = Public BRANDED Brand OBJECT
    val  : Mpz.T;
    mask : Mpz.T;   (* 2^width *)
  OVERRIDES
    typeName := TN;
    toText   := TT;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN
    RETURN "bits[" & Fmt.Int(self.width) & "]"
  END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN
    RETURN self.typeName() & ": 0x" & Mpz.FormatHexadecimal(self.val)
  END TT;

PROCEDURE Get (self : T) : Mpz.T =
  BEGIN RETURN self.val END Get;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN
    (* Truncate: val := v mod 2^width *)
    Mpz.fdiv_r(self.val, v, self.mask)
  END Set;

PROCEDURE New (width : CARDINAL; val : Mpz.T) : T =
  VAR one := Mpz.NewInt(1);
      mask := Mpz.New();
      r : T;
  BEGIN
    Mpz.mul_2exp(mask, one, width);
    r := NEW(T, width := width, val := Mpz.New(), mask := mask);
    (* Truncate initial value *)
    Mpz.fdiv_r(r.val, val, mask);
    RETURN r
  END New;

PROCEDURE ToCardinal (b : T) : Word.T =
  BEGIN
    IF b.width > BITSIZE(Word.T) THEN
      Process.Crash("CastBits.ToCardinal: width " & Fmt.Int(b.width) &
                    " > BITSIZE(Word.T)")
    END;
    RETURN Mpz.get_ui(b.val)
  END ToCardinal;

PROCEDURE ToInteger (b : T) : INTEGER =
  BEGIN
    IF Mpz.fits_sint_p(b.val) = 0 THEN
      Process.Crash("CastBits.ToInteger: value doesn't fit")
    END;
    RETURN Mpz.get_si(b.val)
  END ToInteger;

BEGIN
  EVAL CastType.TypeName(NIL)
END CastBits.
