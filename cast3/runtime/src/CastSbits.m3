MODULE CastSbits;
IMPORT Mpz, Process, Fmt;
IMPORT CastType;

REVEAL
  T = Public BRANDED Brand OBJECT
    val     : Mpz.T;
    modulus : Mpz.T;   (* 2^width *)
    half    : Mpz.T;   (* 2^(width-1) *)
  OVERRIDES
    typeName := TN;
    toText   := TT;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN
    RETURN "sbits[" & Fmt.Int(self.width) & "]"
  END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN
    RETURN self.typeName() & ": " & Mpz.FormatDecimal(self.val)
  END TT;

PROCEDURE Get (self : T) : Mpz.T =
  BEGIN RETURN self.val END Get;

PROCEDURE Wrap (self : T; v : Mpz.T) =
  (* Two's complement wrapping: reduce mod 2^W, then subtract
     2^W if result >= 2^(W-1) *)
  BEGIN
    IF self.width = 0 THEN
      Mpz.set_si(self.val, 0);
      RETURN
    END;
    Mpz.fdiv_r(self.val, v, self.modulus);
    IF Mpz.cmp(self.val, self.half) >= 0 THEN
      Mpz.sub(self.val, self.val, self.modulus)
    END
  END Wrap;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN Wrap(self, v) END Set;

PROCEDURE New (width : CARDINAL; val : Mpz.T) : T =
  VAR one := Mpz.NewInt(1);
      modulus := Mpz.New();
      half := Mpz.New();
      r : T;
  BEGIN
    Mpz.mul_2exp(modulus, one, width);
    IF width > 0 THEN
      Mpz.mul_2exp(half, one, width - 1)
    ELSE
      Mpz.set_si(half, 0)
    END;
    r := NEW(T, width := width, val := Mpz.New(),
             modulus := modulus, half := half);
    Wrap(r, val);
    RETURN r
  END New;

PROCEDURE ToInteger (s : T) : INTEGER =
  BEGIN
    IF Mpz.fits_sint_p(s.val) = 0 THEN
      Process.Crash("CastSbits.ToInteger: value doesn't fit")
    END;
    RETURN Mpz.get_si(s.val)
  END ToInteger;

BEGIN
  EVAL CastType.TypeName(NIL)
END CastSbits.
