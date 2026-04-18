MODULE CastNat;
IMPORT Mpz, Process, Fmt;
IMPORT CastType;

REVEAL
  T = Public BRANDED Brand OBJECT
    val : Mpz.T;
  OVERRIDES
    typeName := TN;
    toText   := TT;
    get      := Get;
    set      := Set;
  END;

PROCEDURE TN (self : T) : TEXT =
  BEGIN
    IF self.hi = NIL THEN
      RETURN "nat"
    ELSE
      RETURN "nat[" & Mpz.FormatDecimal(self.lo) & ".." &
             Mpz.FormatDecimal(self.hi) & "]"
    END
  END TN;

PROCEDURE TT (self : T) : TEXT =
  BEGIN
    RETURN self.typeName() & ": " & Mpz.FormatDecimal(self.val)
  END TT;

PROCEDURE Get (self : T) : Mpz.T =
  BEGIN RETURN self.val END Get;

PROCEDURE Set (self : T; v : Mpz.T) =
  BEGIN
    IF self.hi # NIL THEN
      IF Mpz.cmp(v, self.lo) < 0 OR Mpz.cmp(v, self.hi) > 0 THEN
        Process.Crash("CastNat.set: value " &
          Mpz.FormatDecimal(v) & " out of range [" &
          Mpz.FormatDecimal(self.lo) & ".." &
          Mpz.FormatDecimal(self.hi) & "]")
      END
    ELSE
      IF Mpz.cmp(v, self.lo) < 0 THEN
        Process.Crash("CastNat.set: value " &
          Mpz.FormatDecimal(v) & " < " &
          Mpz.FormatDecimal(self.lo))
      END
    END;
    Mpz.set(self.val, v)
  END Set;

PROCEDURE New (lo, hi, val : Mpz.T) : T =
  VAR r := NEW(T, lo := lo, hi := hi, val := Mpz.New());
  BEGIN
    IF hi # NIL THEN
      IF Mpz.cmp(val, lo) < 0 OR Mpz.cmp(val, hi) > 0 THEN
        Process.Crash("CastNat.New: initial value out of range")
      END
    ELSE
      IF Mpz.cmp(val, lo) < 0 THEN
        Process.Crash("CastNat.New: initial value < lo")
      END
    END;
    Mpz.set(r.val, val);
    RETURN r
  END New;

PROCEDURE NewWidth (width : CARDINAL; val : Mpz.T) : T =
  VAR hi := Mpz.New(); lo := Mpz.NewInt(0); one := Mpz.NewInt(1);
  BEGIN
    (* hi = 2^width - 1 *)
    Mpz.mul_2exp(hi, one, width);
    Mpz.sub(hi, hi, one);
    RETURN New(lo, hi, val)
  END NewWidth;

PROCEDURE ToInteger (n : T) : INTEGER =
  BEGIN
    IF Mpz.fits_sint_p(n.val) = 0 THEN
      Process.Crash("CastNat.ToInteger: value doesn't fit in INTEGER")
    END;
    RETURN Mpz.get_si(n.val)
  END ToInteger;

BEGIN
  EVAL CastType.TypeName(NIL);
  EVAL Fmt.Int(0)
END CastNat.
